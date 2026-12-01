# Changelog

All notable changes to this project will be documented in this file.

The format is based on [Keep a Changelog](https://keepachangelog.com/en/1.0.0/),
and this project adheres to [Semantic Versioning](https://semver.org/spec/v2.0.0.html).

## [Unreleased]

## [0.21.4] - 2026-12-01

### 🐛 Bug Fixes

- **`plot(sol; linewidth=3)` sets the width of the curves, with Plots and with Makie** ([CTBase#672](https://github.com/control-toolbox/CTBase.jl/issues/672)). The case layer gives its defaults (`linewidth = 2`, the step series of a piecewise-constant control) to the `defaults` of the panels, no longer to their `style`, which holds only the group styles of the user. With the precedence of CTBase, the same with both backends, a keyword of `plot` overrides a default, and a group style (`state_style`, `control_style`, …) overrides a keyword of `plot`: `plot(sol, :state; color=:red, state_style=(color=:blue,))` draws in blue with Plots and with Makie.
- The empty cell of a row whose dual is not known stays invisible whatever the user asks: its `alpha = 0` is in the style, above the keywords of `plot` and the `dual_style`.

### 🧪 Testing

- `test_plot_precedence.jl` checks the precedence end to end with Plots and with Makie on the same solutions; the backend-free tests check that the defaults and the group styles are kept apart in the IR.

### 📚 Documentation

- The docstring of `build_figure` states the precedence between the defaults, the keywords of `plot` and the `*_style` keywords.

### 📦 Dependencies

- CTBase `0.30.16`, for the `defaults` of `Plotting.Panel` and the shared precedence rule.

### ✅ Compatibility

- **No breaking change**: no public signature, type or name changed. The `[compat]` of `CTBase` moves to `0.30.16`, which adds the `defaults` of `Plotting.Panel`. **Behaviour change with Makie**: a group style (`state_style`, `control_style`, …) now wins over the same attribute given to `plot`, as it already did with Plots. See [BREAKING.md](BREAKING.md).

## [0.21.3] - 2026-11-25

### ✨ New Features

- **Hamiltonians of a model** ([#532](https://github.com/control-toolbox/CTModels.jl/issues/532)). They are methods of `CTBase.Data.pseudo_hamiltonian` and `CTBase.Data.hamiltonian`, re-exported by `CTModels.Models`. They replace the private builders of CTFlows.
  - `pseudo_hamiltonian(ocp; p0)` returns the pseudo-Hamiltonian `H̃ = p·f + p⁰ℓ` of a problem with a control.
  - `hamiltonian(ocp, u; p0)` returns the Hamiltonian for a control law in feedback form.
  - `hamiltonian(ocp; p0)` returns the Hamiltonian of a control-free problem.
  - A batched state (a `Matrix`, one column per point, as in CTFlows batched flows) gets an `n × batch` buffer; the value sums the columns.
  - `p0` defaults to `-1` for `:min` and `+1` for `:max`. `p0 = 0` is the abnormal case. A sign that contradicts the criterion is rejected (ct-conventions `SGN4`).
- **Constraints by label in the Hamiltonians.**
  - `pseudo_hamiltonian(ocp; constraints=…)` returns the constrained pseudo-Hamiltonian `H(t, x, p, u, μ, v)`, with the multipliers as an explicit argument.
  - `hamiltonian(ocp, u; multipliers=label => μ)` takes the multipliers in feedback form.
  - Path constraints, state boxes and control boxes enter by label; boundary constraints and variable boxes are rejected.
  - The multipliers follow the sign convention of the duals of a solution (`SGN2`, `SGN3`). The active side of a two-sided constraint is read on the sign of the multiplier.
  - A box label gives the effective box of its components, intersected over all the labels that bound them. Two labels bounding the same component cannot both be adjoined: they give the same term, which would be added twice.
  - A batched state (a `Matrix`, one column per point) is accepted with constraints, as without: the boxes take their rows, the path constraints fill an `n × batch` buffer, the multipliers are `d × batch` matrices (or shared by all the points), and the value sums the points. The functions of the model are written on the columns, as the dynamics already was; the Lagrange cost returns the sum over the points.
- `CTModels.Models.is_unnamed_label(label)` tells a label generated for an unnamed constraint (any `gensym`, whose name contains `##`) from a label given by the user. The plot and the model signature share it.

### 🐛 Bug Fixes

- **A plot no longer shows the generated label of an unnamed constraint** ([#526](https://github.com/control-toolbox/CTModels.jl/issues/526)). A constraint written without a label in `@def` gets a generated one, and its row read `u (label##288)`. The row is now named after what is known of the constraint: `box u` for a box on `u`, `path 2` for the row 2 of the path constraints, `dual box u` and `dual path 2` for their duals plotted alone. A generic name holds a space, so it cannot be mistaken for a label; a labelled constraint keeps its name, `u (u_box)`. Plots and Makie share the change.
- **A solution of a model with unnamed constraints written by CTParser can be imported again.** The model signature stored in a file mapped the labels generated by CTModels (`##unnamed#N`) to `""`, but not those generated by CTParser (`label##N`), which differ from one evaluation of `@def` to another: importing the file against a new instance of the model failed on the constraint labels. Both are now ignored, including in files written before.
- **The messages of `build_solution` no longer show the generated label of an unnamed constraint.** When the duals given by label to `build_solution` (or their limits at the switching times) are invalid, the message read `dual size mismatch for the constraint :label##288`, and suggested ``constraint_rows(model, :label##288)``, which is no valid Julia. An unnamed constraint is now described by what is known of it: `unnamed path constraint (rows 2:3)`, `unnamed control box on u`; a labelled one by its kind and label, `path constraint :c1`.

### 🛠 Enhancements

- **The callables returned by the constraint accessors print as named functors** ([#533](https://github.com/control-toolbox/CTModels.jl/issues/533)). `constraint(ocp, label)` returns a `SubPathConstraint` or a `SubBoundaryConstraint` for a nonlinear label, instead of an anonymous closure whose display spelled out a `var"#f#…"` chain; both are now out of place. `path_constraints_nl(ocp)` and `boundary_constraints_nl(ocp)` hold a `CompositeConstraint` whatever the number of declared constraints, instead of the raw user function when there is only one. The values are unchanged.
- An evaluation of the constrained pseudo-Hamiltonian builds the empty variable of a problem without variable once, shared by the pseudo-Hamiltonian and the constraints, and sums the terms of the constraints lazily, without a temporary array. A constrained flow of CTFlows allocates less than with the former CTFlows builders (one label: about 6 to 11 % fewer allocations; two labels: about 26 to 30 % fewer), and is not slower.

### 🧪 Testing

- `test/suite/meta/test_performance.jl`: allocation contract of the constrained Hamiltonians. The CTBase wrappers allocate what the CTModels functor does, and the Hamiltonian with multipliers in feedback form what the composition written by hand does.

### 📚 Documentation

- New page "Hamiltonians" in the OCP Model section.
- The "Constraints" page explains the stacked nonlinear groups and shows what `constraint(ocp, label)` returns, for each kind of constraint.
- ct-conventions pinned at `v0.15.0` in `AGENTS.md`.

### 📦 Dependencies

- `ForwardDiff` is a new test dependency.
- The compat of `CTBase` moves to `0.30.15`, the release that provides the constrained Hamiltonians.

### ✅ Compatibility

- **No breaking changes.** Only the names of the plot rows of unnamed constraints change, which is the fix; the accessors of the constraints return other concrete types, not other calls nor values. See [BREAKING.md](BREAKING.md).

## [0.21.2] - 2026-11-15

### 🐛 Bug Fixes

- **The bounds are no longer drawn in the colour of the first curve with Makie.** The default style of the bound lines was `color=15`, an index into the palette of the backend: pink with Plots, but colour 1 with Makie, whose palette has seven colours. The bounds and the time lines now take the concrete colours of `CTBase.Plotting.COLORS`; nothing changes with Plots
  ([#527](https://github.com/control-toolbox/CTModels.jl/issues/527)).

### 📚 Documentation

- Documentation previews now deploy only when requested with the
  `documentation push preview` label ([#517](https://github.com/control-toolbox/CTModels.jl/issues/517)).
- ct-conventions pinned at `v0.13.0` and ct-agents at `v0.5.0` in `AGENTS.md`; the `Release` workflow of CTActions is called from `.github/workflows/Release.yml`.
- ct-conventions pinned at `v0.14.0` in `AGENTS.md`; the header of `docs/make.jl` gives the docs build command `julia --project=docs docs/make.jl`, the command of CI, instead of `--project=.`, which let the root environment shadow `docs/` (`SITE18`, [ct-conventions#63](https://github.com/control-toolbox/ct-conventions/issues/63)).

### 📦 Dependencies

- The compat of `CTBase` moves to `0.30.14`, the release that provides `CTBase.Plotting.COLORS`.

### ✅ Compatibility

- **No breaking changes.** With Makie, the bounds change colour, which is the fix. See [BREAKING.md](BREAKING.md).

## [0.21.1] - 2026-11-03

### ✨ New Features

- **The duals of the path and boundary constraints are given by label**
  ([#492](https://github.com/control-toolbox/CTModels.jl/issues/492)):
  `build_solution(...; duals=Dict(label => value))`, a path label taking a function of time
  or a matrix on the path grid, a boundary label a number or a vector. CTModels places each
  label on the stacked layout of the model, so a producer no longer rebuilds the row order,
  and a dual can no longer go silently to the wrong label.
- **An absent label is unknown**: `dual(sol, model, :label)` throws a `PreconditionError`
  for it (with the note `infos(sol)[:missing_duals]` as the suggestion); it is never read as
  `0`. A label given as `0` is a known `0`.
- **`Models.constraint_rows(model, label) -> (kind, rows)`**: the rows of a path or
  boundary label in the stacked constraint vector, or the components of a box label. `dual`
  and `constraint` use it.
- **`Solutions.has_dual(sol, model, label)`**: whether the dual of a label is known.
- **Box duals by label and as functions of time**
  ([#493](https://github.com/control-toolbox/CTModels.jl/issues/493)): a state, control or
  variable box label in `duals=` takes its signed dual (`SGN2`/`SGN3`, what `dual` returns),
  split back by CTModels into the lower- and upper-bound multipliers (lossless). The state
  and control box keywords also accept a function `t -> vector`, kept exact. The keywords by
  component stay, not deprecated; one kind is given one way.
- **Limits of the duals at the switching times by label**:
  `SwitchingModel(; duals=Dict(label => (left, right)))`, for path and state / control box
  labels, placed on the layout by `build_solution`. The limits of the box duals are stored as
  signed duals, read with `limits(sw, :state_dual)` and `limits(sw, :control_dual)`.
- **The duals of the state and control boxes are plotted**
  ([#506](https://github.com/control-toolbox/CTModels.jl/issues/506)). The bottom block of
  the `:split` figure is now one row per constraint label — path constraint, state box or
  control box — pairing the constraint (the component with its bounds, for a box) with its
  dual `dual(sol, model, label)`. `:path` draws the left cells and `:dual` the right ones; a
  box whose dual is unknown has no row, and a row whose dual is unknown, next to rows that
  have theirs, keeps an empty right cell (*dual not known*) so that the time axes stay
  aligned. Box labels that are aliases of a component have their row. The dual of a control
  box is drawn as steps with a piecewise-constant control. The box duals draw their jumps at
  the switching times from the limits given by label
  ([#493](https://github.com/control-toolbox/CTModels.jl/issues/493)).
  `PlotCase._assemble_split` takes the paired `rows` in place of `path` and `dual`.

### 🛠 Enhancements

- **Unknown duals are `NaN` in the stored duals**, with the masks of the known rows of every
  kind in the `DualModel` (a `DualMasks`, `nothing` when every row is known): the raw
  accessors (`path_constraints_dual(sol)`, `state_constraints_lb_dual(sol)`, …) never return
  a fake `0`.
- **Serialization format 3**: the masks are written when some rows are unknown, the unknown
  entries (duals and switching limits) are `null` in JSON, and the limits of the box duals
  are saved. Files of earlier formats are read as before, every stored row known.

### 🐛 Bug Fixes

- **Merged initial guesses promote mixed numeric types instead of throwing**
  ([#505](https://github.com/control-toolbox/CTModels.jl/issues/505)). A component
  override whose value does not fit the element type of the block-level data (for
  instance `state=[0, 0]` with a `Float64` component) raised an `InexactError`; the
  merged trajectory now returns a vector promoted to the common type. Compatible
  types are unchanged and the call stays allocation-free.
- **A dynamics assembled from coordinate parts no longer allocates at every call**
  ([#496](https://github.com/control-toolbox/CTModels.jl/issues/496)). Declaring the
  dynamics range by range (`dynamics!(pre, i, f)` — the shape CTParser's `@def` emits
  for `∂(xᵢ)(t) == …`) built a loop over an abstractly-typed vector of parts: each
  call dispatched dynamically and boxed its output view (~96 B per part). The parts
  are now assembled into a `CompositeDynamics`, a callable struct holding them in a
  concretely-typed tuple whose generated call method emits one statically dispatched
  call per part: the built dynamics allocates exactly what the equivalent monolithic
  dynamics allocates.
- **A merged block+component initial guess no longer allocates at every call**
  ([#498](https://github.com/control-toolbox/CTModels.jl/issues/498)). Mixing
  block-level and component-level `initial_guess` data built a `MergedTrajectory`
  iterating a `Dict{Int,Function}` at each evaluation: every override dispatched
  dynamically and its return value was boxed (224 B per call). The overrides are
  now linearised once into a concretely-typed tuple whose generated call method
  emits one statically dispatched call per component: the merged trajectory
  allocates exactly what the equivalent specialised function allocates.
- **Scalar merged initial guesses allocate nothing at all**
  ([#501](https://github.com/control-toolbox/CTModels.jl/issues/501)). The total
  dimension of `Init.MergedTrajectory` is now a type parameter, so the generated
  call method emits the scalar path directly for `dim == 1` — no scratch vector,
  no `Union` return: a one-component merged guess went from 64 B per call to 0 B,
  and both paths infer cleanly (`@inferred`). The scalar path returns the override
  value as is, without converting it to the element type of the base trajectory.

### 📚 Documentation

- **Allocation guards: the raw-vs-wrapper comparison trap is documented**
  ([#502](https://github.com/control-toolbox/CTModels.jl/issues/502)). The
  performance guide gains a section on writing the raw side of a `PERF5` guard
  (one specialised function, shared `const` inputs), and the header of
  `test_performance.jl` now mentions the init-guess functors it covers.

### ✅ Compatibility

- **No breaking changes**: the `dynamics!` signatures and the `build` output are unchanged
  (`Models.dynamics` still returns a `Function`).
- **Deprecated**: the positional keywords `path_constraints_dual` and
  `boundary_constraints_dual` of `build_solution`, and `path_dual` of `SwitchingModel`, still
  work, every row known, but emit a deprecation warning; they will be removed at the next
  breaking release. See [BREAKING.md](BREAKING.md).
- **No breaking changes**: internals only; the `dynamics!` signatures, the `build`
  output (`Models.dynamics` still returns a `Function`), and the
  `Init.MergedTrajectory` constructor are unchanged.

## [0.21.0] - 2026-10-23

### 💥 Breaking Changes

#### The duals of the boxes follow the sign convention of the ecosystem

- **`dual(sol, model, :box_label)`** for a state, control or variable box now follows
  ct-conventions `SGN2`/`SGN3`
  ([OptimalControl.jl#1014](https://github.com/control-toolbox/OptimalControl.jl/discussions/1014)):
  the lower-bound multiplier for a component with a lower bound only, the **upper-bound
  multiplier (`≥ 0`)** for an upper bound only, and the signed **`ub_dual − lb_dual`** for
  two finite bounds or a fixed component. It was `lb_dual − ub_dual` for every component.
- **Why**: the same constraint written as a box and as a path constraint must have the
  same dual (`SGN5`); with `lb − ub`, an upper box had a dual of the opposite sign to an
  upper path constraint.
- **What changes**: the sign of the dual of a box with only an upper bound, and of a
  two-sided box. A box with only a lower bound is unchanged. The stored multipliers
  (`*_constraints_lb_dual`, `*_constraints_ub_dual`) are unchanged.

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

See [BREAKING.md](BREAKING.md).

### ✨ New Features

- **Limits of the path duals in the switching model**
  ([CTFlows.jl#472](https://github.com/control-toolbox/CTFlows.jl/issues/472)).
  `SwitchingModel` gains the component `:path_dual`: the left and right limits of the duals
  of the path constraints at each switching time (keyword `path_dual`, no column when not
  known, the default). `limits`, `left_limit`, `right_limit` accept `:path_dual`. The dual
  panel of the plots (Plots and Makie) splices them like the state, costate and control
  panels: a multiplier that jumps at the entry or exit of a boundary arc is drawn as a
  vertical segment (or a break with `jumps = :none`). They are serialized with the other
  limits (JLD, JSON); a file written before loads with the dual limits not known. The
  solution of a CTFlows flow fills them.

### 🐛 Bug Fixes

- **`dual(sol, model, label)` when the solution holds the duals of some constraints only**.
  For a label whose kind of constraint has no stored dual (e.g. a box or boundary label on
  the solution of a CTFlows flow, which carries the path duals only), `dual` returned a
  function that failed with a `MethodError` when called (box labels), or failed at once
  (boundary labels). It now throws a `PreconditionError` naming the kind of constraint
  and how to get its duals. The message for a solution with no dual at all no longer says
  that a flow solution has none.
- **The producer of a solution can explain its missing duals**: when
  `infos(sol)[:missing_duals]` is a string, it is the suggestion of these
  `PreconditionError`s (CTFlows uses it to say why a flow could not rebuild a dual and how
  to get it).
- **An unknown label is an `IncorrectArgument` on every solution**: the label is checked
  before the duals, so a solution with no dual at all no longer answers an unknown label
  with a `PreconditionError`.

### 📚 Documentation

- *Duals & Diagnostics*: the sign convention (with a reference to ct-conventions
  `SGN1`–`SGN6`), the errors of `dual`, and the dual of a box; the example now gives a
  constraint with a single bound its nonnegative dual.

- ct-agents pinned at `v0.2.0` and ct-conventions at `v0.7.1` in `AGENTS.md`: the recipes (the
  release) are read from a git-ignored clone in `.ct-agents/` at that tag, not from `main`
  of ct-agents, and the proposal of a release states the versions applied. The clone of the
  conventions is now `.ct-conventions/` (it was `.conventions/`), like `.ct-agents/`.
- ct-agents pinned at `v0.3.0` in `AGENTS.md`: at the close of a release the agent runs
  `release.jl audit`, which checks the trail the release left.
- ct-conventions pinned at `v0.9.0` in `AGENTS.md`, which adds the sign rules `SGN1`–`SGN6`.

### ✅ Compatibility

- **Breaking**: the sign of the box duals returned by `dual` (see *Breaking Changes*
  above). Also a near-breaking note: a new field in `SwitchingModel`. See
  [BREAKING.md](BREAKING.md).

## [0.20.0] - 2026-10-19

### 💥 Breaking Changes

- **`Makie.plot(; kwargs...)` is removed**
  ([#466](https://github.com/control-toolbox/CTModels.jl/issues/466)). The zero-argument
  method was type piracy: it redefined `Makie.plot()` for every session loading Makie and
  CTModels. Use `Makie.Figure(; kwargs...)` for an empty canvas. See `BREAKING.md`.
- **A time grid with a repeated time is an error**
  ([#460](https://github.com/control-toolbox/CTModels.jl/issues/460)). `build_solution`
  raises an `IncorrectArgument` when a grid holds the same time twice; it let it through
  before, although a trajectory takes one value at each time. A grid that is not increasing
  is still sorted, with a warning. See `BREAKING.md`.
- **The JSON format uses JSON.jl; `JSON3Tag` is renamed `JSONTag`**
  ([#467](https://github.com/control-toolbox/CTModels.jl/issues/467)). JSON3.jl is
  deprecated in favour of JSON.jl v1. The weak dependency of the `CTModelsJSON` extension
  is now `JSON` (load it with `using JSON`), and the format tag is `JSONTag`.
  `format=:JSON` is unchanged, and so is the format of the files: files written with JSON3
  are still read, and a test checks it against files written by the previous version. An
  export now serializes first, so a value JSON cannot hold (a `NaN`) leaves no half-written
  file. See `BREAKING.md`.

### ✨ New Features

- **Switching structure of a solution**
  ([#460](https://github.com/control-toolbox/CTModels.jl/issues/460)). A `Solution` made of
  phases, typically from an indirect method where the structure is fixed, keeps its
  switching times, a label per phase, and the left and right limits of the state, costate
  and control at every switching time: `build_solution(...; switching=SwitchingModel(...))`
  (default `EmptySwitchingModel()`).
  - Accessors: `switching_model`, `switching_times`, `phase_labels`, `has_switching`,
    `left_limit(sol, component, i)`, `right_limit(sol, component, i)` (a
    `PreconditionError` when the limits of `component` were not stored).
  - The trajectories stay left-continuous. Sampled (matrix) trajectories are interpolated
    with the limits, so the jump is not smeared over the next grid cell.
  - Display: `Switching times` and `Phases` rows in the `Solution`; `SwitchingModel` and
    `EmptySwitchingModel` have their own displays.
  - Plot (Plots and Makie): each jump is a vertical segment; vertical lines at the
    switching times (`switching_style`, styled like the time markers by default); phase
    labels on the control cell (`phase_labels = :control | :all | :none`,
    `phase_labels_style`; an unlabelled phase gets no text); `jumps = :none` breaks the
    curve between the two limits instead of drawing the segment. The plot data comes from the
    building blocks of `CTBase.Plotting` (`splice_jumps`, `switching_vlines`,
    `phase_annotations`), shared with CTFlows.
  - Serialization (JLD2 and JSON): the structure is saved and read back
    (`format_version` 2); files without it load with an `EmptySwitchingModel`.
  - `Solution` gains an eleventh field and type parameter, `switching`; the ten-argument
    positional constructor is kept and builds an `EmptySwitchingModel`.

### 🐛 Bug Fixes

- **Export/import round trip of a `Solution` with unset optional solver fields**
  ([#464](https://github.com/control-toolbox/CTModels.jl/issues/464)). A solution whose
  `iterations`, `constraints_violation`, `message` or `status` are `NotProvided` (as the
  ones built by an indirect method) could be exported but not imported, in JSON and JLD2.
  An unset field is now written as `null` (JSON) / `nothing` (JLD2) and read back as
  `NotProvided`; files holding the string `"NotProvided"` (older versions) are still read.
  A value of the wrong type raises a `ParsingError` instead of a `MethodError`.

### 📚 Documentation

- New page *Switching structure*; the `build_solution` contract, plotting and
  export/import pages describe it.
- ct-conventions pinned at `v0.7.0` in `AGENTS.md`: the release rules `REL1`–`REL7` in the
  index, and a *Recurring tasks* section pointing to the release recipe of ct-agents.

### 🧪 Testing

- Release workflows: `ReleaseGate.yml` (the gate of a release PR, `REL1`–`REL7`) and
  `ReleaseTag.yml` (tag and GitHub release of a merged release PR) call CTActions;
  `Breakage.yml` moves to `breakage-suite.yml` (one report, the `REL1` check of a release
  PR) and also runs on push to `main`; `Documentation.yml` accepts `workflow_dispatch`.

### ✅ Compatibility

- **Breaking changes**: see the migration blocks in [BREAKING.md](BREAKING.md).

## [0.19.8] - 2026-10-14

### 🔧 Fixed

- **One-dimensional initial-guess components are scalars**
  ([#441](https://github.com/control-toolbox/CTModels.jl/pull/441)). For a one-dimensional
  state, control or variable, `build_initial_guess` accepted `[a]`, `t -> [a]`, `N×1` grid
  data or a vector of length-1 vectors, but returned the length-1 vector as is. The
  validated guess now returns the scalar `a`, as everywhere else in CTModels; the accepted
  inputs and the validation errors are unchanged.

### 📚 Documentation

- **Documentation refreshed for developers and experienced users**
  ([#441](https://github.com/control-toolbox/CTModels.jl/pull/441)); end users are
  pointed to OptimalControl.jl.
  - The index now gives the place of CTModels in the ecosystem (CTParser, CTDirect, CTFlows,
    CTSolvers, OptimalControl), all eight modules and the conventions.
  - New pages: *The `build_solution` contract*, for solver authors, and *Plotting
    architecture* (`PlotCase`, the `CTBase.Plotting` figure, the Plots and Makie backends).
  - Fixed: examples follow the one-dimensional-is-scalar rule; the initial-guess formats
    table; the role of CTSolvers (discretisation belongs to CTDirect); the plot `layout`
    semantics; the default control interpolation (`:constant`); the `build_solution`
    docstring on duplicated box bounds (intersected) and on unsorted grids (sorted, with a
    warning).
  - The API reference now covers every source file.
- Pin ct-conventions at `v0.3.0` in `AGENTS.md` (read from a git-ignored clone in
  `.conventions/`, not a submodule, which `Pkg.add` cannot install on Julia 1.10), cite rules by
  identifier, and update the references to the Handbook. `CONTRIBUTING.md` documents it, and
  the spell check excludes `.conventions/`.

### ♻️ Internal

- Removed the unused display helpers `_callable_name` and `_callable_value`.

### ✅ Compatibility

- **Not breaking for valid data**: code that read `init.control(t)[1]` on a
  one-dimensional control keeps working (indexing a `Number` returns it); code that tested
  `init.control(t) isa AbstractVector` in dimension one must expect a `Real`.

## [0.19.7] - 2026-10-10

### 🔧 Fixed

- **`import_ocp_solution` with a model that does not match the file**
  ([#435](https://github.com/control-toolbox/CTModels.jl/issues/435)). The import used to
  fail deep inside the interpolation with an obscure `Matrix dimension mismatch`, or even
  succeed silently with a wrong variable or truncated duals. The file is now checked against
  the model before the solution is rebuilt:
  - an `IncorrectArgument` listing every difference between the file and the model is raised
    for the dimensions of the state, control and variable, the number and labels of the
    constraints, and fixed versus free initial/final times;
  - differences that cannot make the solution unusable (names, criterion, cost type, values
    of fixed times) only produce a warning;
  - exported files now store `"format_version"` and a `"model_signature"`; files exported by
    older versions are still readable, with a reduced check (dimensions and time grids) and
    an informational message.
- **`build_solution` validates more sizes**: the length of `variable`, the number of columns
  of `path_constraints_dual` and the length of `boundary_constraints_dual` must match the
  model (they were previously truncated or failed with a `BoundsError`). The hint of the
  dimension mismatch error no longer suggests padding with zeros for non-dual data.

### 📚 Documentation

- **`@repl` examples rely on REPL-style exception capture**
  ([#418](https://github.com/control-toolbox/CTModels.jl/issues/418)). The `try`/`catch`
  and `showerror(IOContext(stdout, :color => false), e)` workarounds are removed now that
  DocumenterVitepress >= 0.3.5 renders ANSI output correctly; the docs environment requires
  `DocumenterVitepress = "0.3.5"`. The plot `ExtensionError` demo in the display page is a
  static snippet.

### ✅ Compatibility

- **Not breaking for valid data**: code that passed a wrongly sized `variable`, path dual or
  boundary dual to `build_solution` now gets an `IncorrectArgument`.

## [0.19.6] - 2026-10-09

### 🔧 Fixed

- **Accessor error hints** ([#431](https://github.com/control-toolbox/CTModels.jl/issues/431)).
  Improved the diagnostics for free initial and final times and for missing Mayer
  or Lagrange costs. The hints now point to the appropriate accessor or
  `has_*_cost` predicate without exposing internal model types or suggesting
  mutation of an already built model.

### ✅ Compatibility

- **No breaking changes**: only error diagnostics were clarified; function
  signatures and model behavior are unchanged.

## [0.19.5] - 2026-09-17

### 📚 Documentation

- **Drop unresolvable `@extref` in the plotting-extension docstrings**
  ([#427](https://github.com/control-toolbox/CTModels.jl/issues/427)). The `plot!` /
  `Makie.plot` / `Makie.plot!` docstrings cross-referenced the public method as
  `` [`Plots.plot(::CTModels.Solutions.Solution)`](@extref) ``, an anchor that cannot
  exist: the public `Plots.plot` / `Makie.plot` methods on a `Solution` are defined in
  weak-dependency extensions, so the inventory registers only the internal
  `CTModelsPlots._plot` / `CTModelsMakie._plot` helpers. The links are now plain prose.
  This also clears four `@extref` warnings from OptimalControl.jl's docs build, where
  these docstrings are transcluded. Follow-on to
  [#416](https://github.com/control-toolbox/CTModels.jl/issues/416).

### ✅ Compatibility

- **No breaking changes**: documentation sources only; no runtime behavior, public API,
  or migration is affected.

## [0.19.3-beta] - unreleased

### 📚 Documentation

- **Force SVG figures in the docs build**
  ([#423](https://github.com/control-toolbox/CTModels.jl/issues/423)). Under
  DocumenterVitepress every plot was emitted as PNG (Vitepress picks the highest
  MIME priority rather than Documenter.HTML's SVG preference), degrading the
  printed quality. The docs build now disables PNG output and activates the SVG
  backend once, for both the Plots and CairoMakie backends.

- **No `plot` name collision in `@docs` blocks**
  ([#424](https://github.com/control-toolbox/CTModels.jl/issues/424)). `CairoMakie`
  is now loaded with `import` (not `using`) in `docs/make.jl` so its generic
  `plot`/`plot!` methods stay out of `Main` and no longer collide with Plots' in the
  documentation `@docs` blocks, satisfying the meta "no-import" test.

- Converted ordered lists to bullet lists across `src/` and `docs/src/`
  ([#421](https://github.com/control-toolbox/CTModels.jl/issues/421)) for a
  consistent Markdown rendering style.

### ♻️ Internal

- Re-ran `JuliaFormatter` on `docs/make.jl`
  ([#425](https://github.com/control-toolbox/CTModels.jl/issues/425)).

### ✅ Compatibility

- **No breaking changes**: this release only touches documentation sources and the
  docs build configuration; no runtime behavior, public API, or migration is
  affected.

## [0.19.2-beta] - unreleased

### 🔧 Fixed

- **Extension docstring cross-references**
  ([#416](https://github.com/control-toolbox/CTModels.jl/issues/416)). The
  `CTModelsPlots` and `CTModelsMakie` extension docstrings now use the canonical
  `CTModels.Solutions.Solution` path so their `@extref` links resolve in CTModels
  and downstream documentation builds.

### 📚 Documentation

- Corrected the five plotting-extension `@extref` targets to match the
  `objects.inv` inventory entry for `CTModels.Solutions.Solution`.

### ✅ Compatibility

- **No breaking changes**: this release only corrects documentation
  cross-references; no runtime behavior, public API, or migration is affected.

## [0.19.1-beta] - unreleased

### ✨ Added

- **Makie plotting backend — parity with the Plots backend**
  ([#408](https://github.com/control-toolbox/CTModels.jl/issues/408)). The
  `CTModelsMakie` extension now matches `CTModelsPlots` on the full reference
  matrix:
  - **`Makie.plot!`** — `plot!(f::Makie.Figure, sol, …)` and `plot!(sol, …)` (onto
    `Makie.current_figure()`) overlay a solution onto an existing figure. Previously
    threw `NotImplemented`.
  - **`Makie.plot(; kwargs...)`** — a zero-argument empty-canvas figure mirroring
    `Plots.plot(; size=…)`, for the `f = plot(; size=…); plot!(f, sol)` workflow.
  - **Reference-line decorations** (box bounds, initial/final-time markers) and
    **constant controls drawn as steps** now render on the Makie backend, matching
    the Plots output.
  - Needs `CTBase` 0.30.1-beta or later for the `CTBaseMakie` parity backend
    (`[compat]` stays `CTBase = "0.30"`; 0.30.1-beta is the effective floor).

### 🔧 Fixed

- **`:split` layout: a user `label=` now shows the legend** (via CTBase
  0.30.1-beta), on both the Plots and Makie backends, so overlaid solutions can be
  told apart. Previously the label was accepted but never displayed.

### ♻️ Internal

- `ext/case/plot.jl` folded into `ext/CTModelsPlots.jl` and the `ext/case/`
  directory removed — all four extensions are now flat single files, consistent
  with `CTModelsJLD` / `CTModelsJSON`. `Plots.plot(sol)` behaviour, signatures and
  defaults are unchanged.

### 📚 Documentation

- The plotting guide's Makie section is now executed `@example`s (including a
  `plot!` overlay); `serialization/overview.md`, `model/display.md` and `index.md`
  name the Makie backend; `serialization/plotting.md` links the CTBase *Plotting
  Engine* guide's "User Attributes: Series vs Axis" section for the per-backend
  keyword-argument rules. `CairoMakie` added to the docs build.

### ✅ Compatibility

- **No breaking changes**: `Makie.plot!` methods that previously threw
  `NotImplemented` now succeed; nothing is removed or renamed. The internal
  helpers listed for 0.19.0-beta keep their `CTModels.PlotCase` location.

## [0.19.0-beta] - 2026-08-27

### ✨ Added

- **Makie plotting backend (proof of concept)**: new `CTModelsMakie` weak-dependency
  extension (trigger: `Makie`). Load a Makie backend package (`CairoMakie`,
  `GLMakie`, …) and `plot(sol)` renders a `Makie.Figure`; the backend is chosen by
  which package is loaded (`Plots` → Plots, `Makie` → Makie), with identical
  `description` and keyword arguments. Part of the plot-engine roadmap
  ([#366](https://github.com/control-toolbox/CTModels.jl/issues/366)).
  - Scope: `plot` only. Not yet handled (parity follow-up): `plot!` (overlay,
    throws `NotImplemented`), the reference-line decorations (box bounds,
    initial/final time markers), and step/scatter control curves — constant
    controls render as lines.
  - Requires `CTBase` ≥ 0.30 (`Plotting.MakieBackend` + `CTBaseMakie`).

### ♻️ Internal

- The backend-free plotting case layer (vocabulary, gating, panel/decoration
  builders, layout assembly, `build_figure`) moved from the `CTModelsPlots`
  extension into a new `src` submodule, `CTModels.PlotCase`, so the Plots and Makie
  extensions share it. `Plots.plot(sol)` behaviour, signatures and defaults are
  unchanged.

## [0.18.0] - 2026-08-23

### 💥 Changed

- **`Components.times(sol)` is now a simple alias for `Components.time_grid(sol)`**
  ([#310](https://github.com/control-toolbox/CTModels.jl/issues/310)). It previously
  returned the solution's `AbstractTimesModel` metadata (fixed/free descriptors,
  names) — for a free time, that struct only carries an index into the optimisation
  variable, so the value was unusable without manually indexing `sol.variable`.
  `times(sol)` now returns the discretised time grid, exactly like `time_grid(sol)`
  (including the optional `component` argument, e.g. `times(sol, :state)`).

### 🐛 Fixed

- **`Components.initial_time(sol)` / `final_time(sol)` no longer throw
  `MethodError` when the initial or final time is free**
  ([#310](https://github.com/control-toolbox/CTModels.jl/issues/310)). They called
  `initial_time(sol.times)` / `final_time(sol.times)` without passing `sol.variable`,
  which only has a method for the fixed-time case. The dispatch matrix on
  `TimesModel` is now complete (fixed/free × with/without a variable, vector or
  scalar), and the solution-level accessors always pass `Components.variable(sol)`.

See [BREAKING.md](BREAKING.md) for migration notes.

## [0.17.1] - 2026-08-23

### 🐛 Bug Fixes

- **`export_ocp_solution`/`import_ocp_solution` no longer double-append the format
  extension** ([#399](https://github.com/control-toolbox/CTModels.jl/issues/399)).
  `filename` is documented as a base name — the `.jld2`/`.json` extension is added
  automatically — but a caller who already included it (`filename="sol.jld2"`) ended up
  with `sol.jld2.jld2`. A new private helper, `Serialization._ensure_extension`, detects
  the extension case-insensitively before appending, used by both extensions
  (`CTModelsJLD`, `CTModelsJSON`) for both export and import.

### ✅ Compatibility

- **No breaking changes**: `filename` now additionally accepts names already ending in
  the target extension; behavior for names that don't is unchanged. See
  [BREAKING.md](BREAKING.md).

## [0.17.0] - 2026-08-16

### 🐛 Fixed

- **`variable` and its box-constraint duals now follow "1-D is a scalar" consistently.**
  `Components.variable(sol)` already returned a `Float64` for a 1-D `variable`
  (`variable_dimension(ocp) == 1`), but this scalar was previously written raw into
  JLD2/JSON exports, breaking `import_ocp_solution` on re-import
  ([OptimalControl.jl#857](https://github.com/control-toolbox/OptimalControl.jl/issues/857)).
  `_serialize_solution` now normalizes `"variable"` to a `Vector{Float64}` on the wire
  (`Solutions._as_vector`), and both importers (`_extract_time_vector` in
  `Serialization`, and the JSON extension) accept the scalar format from
  already-exported files as well, so existing exports remain importable without
  re-exporting.
- **`Solutions.variable_constraints_lb_dual(sol)` / `ub_dual(sol)` now follow the same
  convention** ([#393](https://github.com/control-toolbox/CTModels.jl/issues/393)):
  they return a `Float64` for a 1-D `variable`, matching `variable(sol)` itself,
  instead of always returning a `Vector{Float64}`. `DualModel`'s storage type and
  `build_solution`'s internal coercion were updated accordingly; the two other
  time-dependent duals families already followed this convention. Export/import
  normalize the same way as `variable`.
- **`plot(sol)` no longer crashes with `IncorrectArgument: a VBox needs at least
  one child` when the OCP has zero nonlinear path constraints**
  ([#392](https://github.com/control-toolbox/CTModels.jl/issues/392)). CTDirect
  always builds a real `zeros(N, dpc)` matrix for `path_constraints_dual`, even
  when `dpc == 0`, so the accessor is never `nothing` — only zero-width. The
  plot recipe's `do_plot_dual` gate now also requires
  `Components.dim_path_constraints_nl(ocp) > 0`, mirroring the existing
  `do_plot_path` guard, instead of relying on `!isnothing(...)` alone.

See [BREAKING.md](BREAKING.md) for migration notes.

## [0.16.1] - 2026-08-01

### 📚 Documentation

- **Cross-reference roles fixed for downstream documentation.** Docstrings across
  `src/` and `ext/` now use `@extref CTModels...` instead of bare `@ref` for
  cross-submodule links (`Models`, `Solutions`, `Components`, …), so links resolve
  correctly both in CTModels' own docs build and when transcluded into a
  downstream package's docs (e.g. CTFlows extending `CTModels.Components`
  generics). `docs/make.jl` registers a self-referencing `InterLinks` entry for
  `CTModels`, checking the local build's `objects.inv` first and falling back to
  the published inventory.
- **No breaking changes**: docs-only change, no source/API impact.
  See [BREAKING.md](BREAKING.md).

## [0.16.0] - 2026-07-30

### 📦 Stable Release

This is the first stable release of the 0.16 series. It consolidates all
beta releases from 0.15.x into a stable baseline.

- **CTBase compat bumped to `0.29`**: CTBase `0.29` is now the minimum
  supported version (compat `0.29` in `Project.toml` and `docs/Project.toml`).
- **No new breaking changes** beyond those already introduced in the 0.15.x
  beta series. See [BREAKING.md](BREAKING.md) for the full migration guide.
- **All 70 411 tests pass.**

## [0.15.3-beta] - 2026-07-13

### 📦 Dependencies

- **Widened CTBase compatibility**: Extended support to CTBase 0.28 (compat now
  `0.27, 0.28` in both `Project.toml` and `docs/Project.toml`).
- **No breaking changes**: Full backward compatibility maintained with CTBase 0.27.
  No source changes required. See [BREAKING.md](BREAKING.md).

## [0.15.2-beta] - 2026-07-10

### 🐛 Bug Fixes

#### **Models** — constraint-by-label functors are AD-differentiable

- **`SubPathConstraint` and `SubBoundaryConstraint` now allocate their intermediate buffer
  with `eltype(r)`** (the caller's buffer element type) instead of a hard-coded `Float64`
  vector. Combined with the CTBase `to_out_of_place` fix (≥ 0.27.4-beta), the out-of-place
  functor returned by `Models.constraint(model, label)` for a `:path`/`:boundary` constraint
  can now be differentiated through (e.g. `ForwardDiff.Dual` inputs), which previously threw
  `MethodError: Float64(::Dual)`.
- **Why**: needed to differentiate a path constraint referenced by label through a
  constrained CTFlows `:total` Hamiltonian flow.
- **No breaking changes**: purely additive; behaviour on `Float64` buffers is unchanged.
  See [BREAKING.md](BREAKING.md).

## [0.15.1-beta] - 2026-07-09

### ✨ New Features

- **`EmptyDualModel` sentinel for dual-free solutions.** Solutions produced by flows (via
  `build_solution` without dual keywords) now carry an `EmptyDualModel` instead of an
  all-`nothing` `DualModel`. This distinguishes solutions with actual dual data from those
  with none, without state augmentation.
- **`has_duals(sol)` predicate.** New trait function returns `true` for solutions with
  dual variables, `false` for those with `EmptyDualModel`. Used by `show` and plotting
  to gate dual-related output.

### 🔧 Compatibility

- No breaking changes. Existing code building solutions with no duals continues to work
  unchanged; the distinction is internal.

## [0.15.0-beta] - 2026-07-09

### 🔄 Refactoring

- **Plotting migrated to the `CTBase.Plotting` engine.** The monolithic `CTModelsPlots`
  extension (`ext/plot.jl`, `ext/plot_default.jl`, `ext/plot_utils.jl`, ~2100 lines) is
  replaced by a thin **case layer** (`ext/case/`, ~430 lines) that names and samples the
  optimal-control quantities, chooses a layout template and delegates all layout and
  rendering to the generic, backend-agnostic `CTBase.Plotting` IR. The public
  `Plots.plot` / `plot!` API and all options (`layout`, `control`, `time`, the `*_style`
  and `*_bounds_style` keywords, `time_style`, `color`, `size`) are unchanged.

### 💥 Breaking

- **Phase-plot recipe removed.** The 4-argument `@recipe plot(sol, model, xx, yy, time)`
  used for state/costate/control phase portraits (e.g. `plot(sol, model, (:state,1),
  (:state,2))`) is no longer provided. The `plot(sol, description...)` API is unchanged.
- **Rendering differences** (behaviour frozen by the test matrix, not pixels): default
  figure sizes now come from the engine heuristic (≈180 px per row instead of 140), and
  the constant-series `ylims` guard uses an absolute tolerance (`1e-8`) instead of the
  former relative `1e-3`.

### 🔧 Compatibility

- `CTBase` compat bumped to `"0.27"` (the `Plotting` engine). Correct `:split` row heights
  need CTBase ≥ `0.27.1-beta` (geometry-aware `:auto` weights).

## [0.14.1-beta] - 2026-06-30

### ✨ New Features

- **`Base.show` for `InitialGuess` and `PreInitialGuess`**: display methods added
  in `Init/show.jl` using the CTBase palette (`CTBase.Core.get_format_codes`).
- **`Base.show` for `Solution` relocated**: moved from `Display/solution.jl` to
  `Solutions/show.jl`, now using `fmt.success` / `fmt.error` for solver status.

### 🔄 Refactoring

- **Display migrated to CTBase palette**: `definition.jl` and `mathematical.jl`
  now use `CTBase.Core` format codes (`fmt.emphasis`, `fmt.keyword`) instead of
  custom ANSI helpers. Removed `_ansi_color`, `_ansi_reset`, `_print_ansi_styled`
  from `ansi.jl` (only `__print` remains).
- **Docstring audit**: all docstrings qualified with proper module paths and
  standardized sections across `Building/`, `Solutions/`, and extensions.

### 📚 Documentation

- **Migrated to DocumenterVitepress**: new Vitepress-based docs site with custom
  theme, MathJax plugin, Julia REPL transformer, and version picker component.
- **New getting-started guide**: comprehensive install + walkthrough page.
- **API reference refactored**: unified Internals page, subdirectory layout.

### 🧪 Tests

- **`test_initial_guess_show.jl`**: 23 tests for InitialGuess/PreInitialGuess display.
- **`test_solution_show.jl`**: 15 tests for Solution display.

## [0.14.0-beta] - 2026-06-28

### ✨ New Features

- **Control-dependence trait on `Model`**: `Model` now implements the
  `CTBase.Traits.ControlDependence` contract (`has_control_dependence_trait` /
  `control_dependence`), reporting `ControlFree` for an `EmptyControlModel` and
  `WithControl` otherwise — read from the control model **type**, not the dimension.
  This enables trait-based dispatch on control presence in downstream packages (e.g.
  CTFlows routing `Flow(ocp)`).

### 🔄 Refactoring

- **`is_control_free` / `has_control` migrated to `CTBase.Traits`**: these predicates are
  now generic functions owned by `CTBase.Traits`; CTModels re-exports them (so
  `CTModels.Models.is_control_free` / `has_control` keep working unchanged). As a result
  `is_control_free` is now **type-stable** (derived from the control model type instead of
  `control_dimension(ocp) == 0`).

### 📦 Dependencies

- **CTBase compat bumped to `0.26`** (adds the `ControlDependence` trait family). Docs
  environment compat bumped accordingly.

### 📚 Documentation

- Added a *Control dependence* subsection to the model *Types and traits* guide.

### ✅ Compatibility

- **No breaking changes**: the predicate names and behaviour are preserved via re-export.
  See [BREAKING.md](BREAKING.md).

## [0.13.3-beta] - 2026-06-26

### 📦 Dependencies

- Widen CTBase compat to `0.24, 0.25` (CTBase 0.25 moves `NotProvided`/`NotProvidedType` to `CTBase.Core`; CTModels has no source change).

## [0.13.2-beta] - 2026-06-25

### 📦 Dependencies

#### CTBase Compatibility Update

- **Widened CTBase compatibility**: Extended support to CTBase 0.24
- **No breaking changes**: Full backward compatibility maintained with previous CTBase versions
- **Forward compatibility**: Now compatible with CTBase 0.24
- **Note**: CTBase 0.24 adds the Differentiation submodule; CTModels is source-compatible with no code changes required

#### Test Environment Robustness

- **Weakdeps mirrored to [extras]**: JLD2, JSON3, and Plots dependencies mirrored into `[extras]` section for improved test environment robustness
- **No user impact**: Existing code continues to work unchanged

## [0.13.1-beta] - 2026-06-25

### 📦 Dependencies

#### CTBase Compatibility Update

- **Widened CTBase compatibility**: Extended support to CTBase 0.23
- **No breaking changes**: Full backward compatibility maintained with previous CTBase versions
- **Forward compatibility**: Now compatible with CTBase 0.23
- **Note**: CTModels does not consume `CTBase.Data` directly; no code changes required

## [0.13.0-beta] - 2026-06-24

### 📦 Dependencies

#### CTBase Compatibility Update

- **Updated CTBase compatibility**: Extended support to CTBase 0.22
- **No breaking changes**: Full backward compatibility maintained with previous CTBase versions
- **Forward compatibility**: Now compatible with CTBase 0.22

### 🔧 Internal Changes

#### Trait Types Migration to CTBase.Traits

- **Time-dependence types**: `TimeDependence`, `Autonomous`, and `NonAutonomous` are now imported from `CTBase.Traits` instead of being defined locally
- **Predicate migration**: `is_autonomous`, `is_nonautonomous`, `is_variable`, `is_nonvariable`, and `has_variable` are now generic functions owned by `CTBase.Traits`
- **Model trait contract**: `Model` now implements the trait contract with `has_time_dependence_trait(::Model) = true` and `time_dependence(::Model{TD}) = TD`
- **Variable dependence**: `variable_dependence(ocp)` now dispatches on the *type* of the variable model (`EmptyVariableModel ⟹ Fixed`, otherwise `NonFixed`)
- **Type stability**: Removes `is_variable`↔`variable_dependence` recursion for improved type stability
- **Backward compatibility**: All predicates are re-exported from `CTBase.Traits` for seamless migration
- **Control-specific**: `is_control_free` and `has_control` remain in CTModels (control-specific)

## [0.12.0-beta] - 2026-06-22

### 📦 Dependencies

#### CTBase Compatibility Update

- **Updated CTBase compatibility**: Extended support to CTBase 0.21
- **No breaking changes**: Full backward compatibility maintained with previous CTBase versions
- **Forward compatibility**: Now compatible with CTBase 0.21

## [0.11.0-beta] - 2026-06-21

### 🚀 Enhancements

#### Simplified Solution Reconstruction API

- **Simplified `_reconstruct_solution_from_data`**: All duals and `control_interpolation` are now read directly from the imported data dictionary instead of being passed as optional arguments
- **Cleaner API**: Removed 9 optional arguments, making the function signature simpler and less error-prone
- **Better maintainability**: All required data must be present in the imported dictionary, ensuring consistency
- **Improved documentation**: Updated docstrings to reflect the new simplified API

#### Added Unit Tests for Serialization

- **New test file**: `test_serialization_units.jl` with focused unit tests for serialization helpers
- **Coverage**: Tests for `_discretize_function`, `_discretize_dual`, `_serialize_solution`, and `_reconstruct_solution_from_data`
- **Round-trip verification**: Tests for duals from DualSlice/BoxDualDiff in both JSON and JLD2 formats
- **Type pinning tests**: Verify that reconstructed solutions preserve correct time grid model types

### 🐛 Bug Fixes

- **Fixed control_interpolation handling**: Now consistently read from data dictionary instead of using default fallback
- **Fixed dual reconstruction**: All duals are now properly reconstructed from imported data

### 💥 Breaking Changes

#### Removed Legacy `time_grid_dual` Key Support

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

## [0.10.3-beta] - 2026-06-15

### 📦 Dependencies

#### CTBase Compatibility Update

- **Updated CTBase compatibility**: Extended support from CTBase 0.18, 0.19 to CTBase 0.18, 0.20
- **No breaking changes**: Full backward compatibility maintained with CTBase 0.18 and 0.19
- **Forward compatibility**: Now compatible with CTBase 0.20

## [0.10.1] - 2026-04-22

### 🚀 Enhancements

#### Clarified :exa Backend Error Message

- **Improved error message**: `get_build_examodel` now clearly explains that the Exa (:exa) modeler is unavailable for functional API (macro-free) models
- **Actionable suggestions**: Error message now suggests using ADNLP (:adnlp) or the @def macro from CTParser.jl
- **Better context**: Error reason explains the root cause (functional API does not generate Exa builder)
- **Regression test**: Added `test_build_examodel.jl` to verify error message content

### 🐛 Bug Fixes

- Fixed misleading error message that incorrectly suggested "dynamics" instead of "Exa modeler"

## [0.10.0] - 2026-04-20

### 📦 Release

- Initial stable release version (no breaking changes from 0.9.15-beta)

## [0.9.15-beta] - 2026-04-18

### 🚀 Enhancements

#### Box Constraint Aliases for Label Resolution

- **Unified source of truth**: Removed `original_dict` from `ConstraintsModel` and `original_constraints()` accessor
- **Aliases field**: Added `aliases::Vector{Vector{Symbol}}` as 5th element in box constraint tuples
- **Label resolution**: `constraint(model, label)` and `dual(sol, model, label)` now resolve labels via aliases
- **Effective bounds**: Returns intersected bounds when multiple constraints declared on same component
- **Per-component duals**: Dual matrices sized by state/control/variable dimension, not by number of declarations
- **Deduplication warning**: Single warning per component when duplicate bounds are declared

#### Dual Dimension Function Clarification

- **Renamed functions**: `dim_*_constraints_box(sol)` → `dim_dual_*_constraints_box(sol)` for clarity
- **Multiple dispatch**: `_dual_dimension` uses dispatch on `Nothing` (→ 0) and `Function` (→ length at t0)
- **Display improvement**: Dual variables only displayed if model has declared constraints
- **New exports**: `dim_dual_state_constraints_box`, `dim_dual_control_constraints_box`, `dim_dual_variable_constraints_box`

#### Optional Definition with EmptyDefinition Sentinel

- **Type hierarchy**: Introduced `AbstractDefinition` with concrete types `Definition(expr::Expr)` and `EmptyDefinition` (sentinel)
- **Optional definition**: `PreModel.definition` defaults to `EmptyDefinition()` instead of `nothing`
- **Model parametric**: `Model` is now parametric on `DefinitionType<<:AbstractDefinition`
- **Expression getter**: Added `expression()` function to extract `Expr` from `AbstractDefinition`
- **Build relaxation**: Removed precondition requiring definition in `build()`
- **Display refactor**: Split `Display/print.jl` into 5 focused files by responsibility
- **Code organization**: Moved definition setters to `Components/definition.jl`, Model getters to `Building/model.jl`

#### API Enhancements

```julia
# Definition is now optional
pre = PreModel()
pre.definition isa EmptyDefinition  # true by default

# Set definition via setter (auto-wraps Expr)
definition!(pre, quote
    t ∈ [0, 1], time
    x ∈ R, state
    u ∈ R, control
    ẋ(t) == u(t)
    ∫(0.5u(t)^2) → min
end)

# Extract expression
expr = expression(pre.definition)  # Returns the Expr

# Build without definition is now valid
model = build(pre)  # Works even without definition
```

#### User-Facing Model Predicates

- **New predicates**: Added user-friendly predicate methods for `Model` instances
- **Exclusive to Model**: Predicates are only available for immutable `Model`, not `PreModel`
- **Consistent naming**: Follows pattern `has_*` for presence checks, `is_*` for property checks
- **New exports**: `has_variable`, `has_control`, `has_abstract_definition`, `is_abstractly_defined`, `is_nonautonomous`, `is_nonvariable`

#### Predicate API Enhancements

```julia
# Check if problem has optimisation variables
has_variable(model)       # Alias for is_variable(model)
is_nonvariable(model)    # Opposite of is_variable(model)

# Check if problem has control input
has_control(model)        # Opposite of is_control_free(model)

# Check if problem has abstract definition
has_abstract_definition(model)      # Checks if definition is non-empty
is_abstractly_defined(model)        # Alias for has_abstract_definition

# Check time dependence
is_nonautonomous(model)             # Opposite of is_autonomous(model)
```

### 📊 API Changes

- **Breaking**: `is_variable(ocp::PreModel)`, `is_control_free(ocp::PreModel)`, `is_autonomous(ocp::PreModel)` removed
- **New exports**: `has_variable`, `has_control`, `has_abstract_definition`, `is_abstractly_defined`, `is_nonautonomous`, `is_nonvariable`
- **Display code**: Internal display functions use `__is_*_empty` predicates for PreModel, public predicates for Model

### 🔧 Internal Changes

- **Predicate refactoring**: Removed `__is_*_set` methods for `Model` (only `__is_*_empty` remains)
- **PreModel access**: Display code uses direct field access (`ocp.autonomous`) and internal predicates (`__is_variable_empty`, `__is_control_empty`)
- **Model access**: Public predicates (`is_variable`, `is_control_free`, `is_autonomous`) work for Model only
- **Test updates**: Migrated tests to use internal predicates for PreModel, public predicates for Model

## [0.9.14] - 2026-04-12

### 🚀 Enhancements

#### Automatic Grid Extension for Memory Optimization

- **Automatic grid unification**: Time grids that differ by only the last element (e.g., `T_control = T_state[1:end-1]`) are automatically extended to enable `UnifiedTimeGridModel`
- **Memory optimization**: Extending grids allows using `UnifiedTimeGridModel` instead of `MultipleTimeGridModel`, reducing memory overhead
- **No data modification**: Trajectory data matrices remain unchanged; interpolation automatically handles extended grids via `T[1:N]`
- **Transparent behavior**: Extension is automatic and requires no user intervention
- **Extension condition**: Only applies when a grid is a strict prefix (missing exactly the last element): `length(T_short) == length(T_long) - 1` AND `T_short == T_long[1:end-1]`

#### Improved Memory Efficiency

- **More unified grids**: Solutions with "almost identical" grids now benefit from unified grid model
- **Reduced storage**: Single grid stored instead of multiple separate grids
- **Same API**: No changes to user-facing API; behavior is fully backward compatible

### 📊 API Changes

```julia
# No API changes - behavior is automatic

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

### 🔧 Internal Changes

- **New function**: Added `_extend_grid_to_match()` helper function in `solution.jl`
- **Grid extension logic**: Integrated into `build_solution()` after validation, before grid detection
- **Reference grid selection**: Automatically selects longest grid as reference for extension
- **All grids extended**: `T_state`, `T_control`, `T_costate`, and `T_path` are all checked for extension
- **Updated docstring**: Added "Automatic Grid Extension" section to `build_solution()` documentation

### 🧪 Testing

- **New test file**: Added `test/suite/ocp/test_grid_extension.jl`
- **Unit tests**: Tests for extension logic (strict prefix detection, no extension for different grids)
- **Integration tests**: Tests for grid unification after extension
- **Coverage**: 8 tests passing, covering all extension scenarios

## [0.9.12-beta] - 2026-04-03

### 🚀 Enhancements

#### Default Component for Multiple Time Grid Solutions

- **Default time grid access**: `time_grid(sol)` now works for `MultipleTimeGridModel` without explicit component specification
- **Sensible default**: When no component is specified, defaults to `:state` grid (most commonly used)
- **Consistent API**: Same `time_grid(sol)` syntax works for both unified and multiple time grid solutions
- **Backward compatibility**: All existing code with explicit component specification continues to work unchanged

#### Improved Developer Experience

- **Reduced verbosity**: No need to specify `:state` component for most common use case
- **Intuitive behavior**: State trajectory is the natural default for optimal control problems
- **Cleaner code**: Simplified access to time grids in multi-grid solutions

### 📊 API Changes

```julia
# Before (required component specification)
time_grid(sol_multi, :state)  # Required for MultipleTimeGridModel
time_grid(sol_unified)        # Worked for UnifiedTimeGridModel

# After (consistent behavior)
time_grid(sol_multi)          # Now works! Defaults to :state
time_grid(sol_multi, :state)  # Still works (explicit)
time_grid(sol_unified)        # Still works (unchanged)
```

### 🔧 Internal Changes

- **Default function**: Added `__time_grid_default_component()::Symbol = :state` in `defaults.jl`
- **Method signature**: Updated `time_grid` method for `MultipleTimeGridModel` with default parameter
- **Removed exception**: Eliminated method that threw `IncorrectArgument` for missing component
- **Enhanced tests**: Updated test suites to verify new default behavior

### 🧪 Testing

- **Comprehensive coverage**: All existing tests pass with new behavior
- **Default behavior tests**: Added tests for automatic component selection
- **Compatibility verification**: Confirmed backward compatibility with explicit specifications
- **Integration testing**: End-to-end testing of multi-grid workflows

### 📝 Migration Notes

- **No breaking changes**: Existing code continues to work unchanged
- **Optional enhancement**: Can adopt new shorter syntax when convenient
- **Explicit still supported**: `time_grid(sol, :component)` syntax remains fully functional

---

## [0.9.11] - 2026-03-31

### 🔧 Internal Improvements

#### Code Quality and Maintenance

- **Code formatting**: Applied JuliaFormatter across entire codebase for consistent style
- **Enhanced readability**: Improved code formatting in interpolation, serialization, and display modules
- **Test formatting**: Updated test files for better maintainability
- **Zero functional changes**: All APIs remain unchanged, formatting only

#### Development Workflow

- **CompatHelper enhancement**: Added subdirectories input to CompatHelper workflow for better dependency management
- **Automated formatting**: Integrated JuliaFormatter in CI/CD pipeline
- **Development tools**: Improved development experience with consistent code style

### 📚 Documentation

- **No breaking changes**: This release focuses on internal code quality
- **Maintained compatibility**: All existing functionality preserved
- **Enhanced maintainability**: Cleaner codebase for future development

---

## [0.9.10-beta] - 2026-03-17

### 🎨 Documentation Enhancements

#### ANSI Color Support for Documenter

- **Printstyled to ANSI migration**: Replaced `printstyled()` calls with raw ANSI escape sequences for Documenter compatibility
- **Color preservation**: Colors now appear correctly in both terminal and generated HTML documentation
- **ANSI helper functions**: Added `_ansi_color()`, `_ansi_reset()`, and `_print_ansi_styled()` utilities
- **Documenter integration**: ANSI sequences automatically converted to CSS classes (`sgrXX`) in HTML output
- **Zero breaking changes**: Complete backward compatibility maintained for existing terminal usage

### 🔧 Internal Improvements

- **Display system refactoring**: 7 `printstyled()` calls migrated in `src/Display/print.jl`
- **Enhanced color support**: Bold and colored text now works in documentation examples
- **Performance optimized**: ANSI sequences have minimal overhead compared to `printstyled()`
- **Test coverage**: All display tests passing with new ANSI implementation

### 📚 Documentation Quality

- **Better visual hierarchy**: Mathematical problem definitions now properly colored in docs
- **Improved readability**: "Abstract definition", "minimize", and "subject to" sections highlighted
- **Consistent experience**: Terminal and documentation displays now visually identical

---

## [0.9.9-beta] - 2026-03-17

### 🚀 Major Features

#### Flexible Control Interpolation System

- **Dual interpolation support**: Both piecewise constant (`:constant`) and piecewise linear (`:linear`) interpolation for control signals
- **Configurable interpolation**: New `control_interpolation` keyword argument in `build_solution` signatures
- **Dynamic plotting**: Automatic seriestype selection based on interpolation type (`:steppost` for constant, `:path` for linear)
- **Serialization support**: Full round-trip preservation of interpolation type in JSON/JLD2 formats
- **Backward compatibility**: Existing files without `control_interpolation` field default to `:constant`

#### Enhanced Control Architecture

- **ControlModelSolution**: Added `interpolation::Symbol` field to store interpolation type
- **Accessors**: New `control_interpolation(sol::Solution)` and `interpolation(model::ControlModelSolution)` methods
- **Default system**: Centralized `__control_interpolation()::Symbol = :constant` method for consistent defaults
- **Export system**: `control_interpolation` added to CTModels exports for public API access

### 📊 API Enhancements

```julia
# Flexible interpolation in build_solution
sol = CTModels.build_solution(ocp, T_state, T_control, T_costate, T_path, X, U, v, P; 
                           control_interpolation=:linear)  # or :constant

# Access interpolation type
interp_type = CTModels.control_interpolation(sol)  # Returns :constant or :linear

# Automatic plotting adaptation
plot(sol, :control)  # Uses :steppost for constant, :path for linear
```

### 🔧 Serialization & Compatibility

- **JSON/JLD2 preservation**: Interpolation type survives complete export/import cycles
- **Backward compatibility**: Files without interpolation field default to `:constant`
- **Cross-format compatibility**: JSON ↔ JLD2 interpolation preservation verified
- **Comprehensive testing**: 1751 tests passing with full serialization coverage

### 🧪 Testing & Quality

- **Comprehensive test suite**: 96 new interpolation-specific tests added
- **Integration testing**: End-to-end testing from creation to serialization to plotting
- **Compatibility testing**: Backward compatibility with existing solutions verified
- **Performance validation**: No performance impact on existing workflows

### 📝 Internal Improvements

- **Consistent defaults**: `__control_interpolation()` method used across all components
- **Clean architecture**: Separation of interpolation logic from core functionality
- **Enhanced extensions**: JSON and JLD2 extensions updated with interpolation support
- **Documentation**: Complete docstrings and examples for new features

---

## [0.9.8-beta] - 2026-03-16

### 🚀 Major Features

#### Piecewise Constant Interpolation for Control Signals

- **New `ctinterpolate_constant` function**: Implements right-continuous steppost behavior for control signals
- **Control interpolation**: Controls now use `interpolation=:constant` by default in `build_solution`
- **Plotting integration**: Default `seriestype=:steppost` for control plotting, consistent with interpolation
- **Performance optimized**: Manual implementation ~20x-8600x faster to create, 10-21% faster for multiple evaluations

#### Enhanced Interpolation System

- **Parameterized interpolation**: `build_interpolated_function` now accepts `interpolation::Symbol` (`:linear`, `:constant`)
- **Manual `ctinterpolate`**: Replaced Interpolations.jl dependency with high-performance manual implementation
- **Flat extrapolation**: Both interpolation functions use flat extrapolation (returns boundary values)

### 📊 Performance Improvements

- **Creation speed**: Manual interpolation objects are ~20x-8600x faster to create
- **Evaluation speed**: 10-21% faster for multiple evaluations
- **Memory efficiency**: Zero allocations for interpolation object creation
- **Benchmark verified**: Comprehensive performance testing in `.extras/benchmark_interpolation.jl`

### 🧪 Testing

- **3456 tests pass**: Complete test coverage including new interpolation functionality
- **75 interpolation tests**: Unit tests + comprehensive integration tests
- **Behavior verification**: Tests confirm right-continuous steppost behavior
- **Integration testing**: End-to-end testing from `build_solution` to `control()` interpolation
- **Performance benchmarking**: Comprehensive testing in `.extras/benchmark_interpolation.jl`

### 📝 API Changes

```julia
# New constant interpolation
interp = CTBase.Interpolation.ctinterpolate_constant(x, f)  # Right-continuous steppost

# Enhanced interpolation helpers
fu = OCP.build_interpolated_function(U, T, dim, type; interpolation=:constant)

# Control plotting with steppost (automatic)
plot(sol, :control)  # Uses seriestype=:steppost by default
```

### 🔧 Internal Changes

- **Dependency reduction**: Manual interpolation implementation reduces Interpolations.jl dependency
- **Code clarity**: Explicit interpolation behavior with comprehensive documentation
- **Cohesion**: Interpolation and plotting behaviors are now fully consistent

---

## [0.9.7] - 2026-03-11

### Added - 0.9.7

- **OCP Without Control Input**: Optimal control problems can now be built and solved without defining a control variable (`control_dimension(ocp) == 0`)
  - `PreModel` defaults to an `EmptyControlModel()` when `control!` is not called
  - `build` accepts models without control while preserving backward compatibility

### Changed - 0.9.7

- **Relaxed Preconditions**: `dynamics!` and `objective!` no longer require control to be set (control is optional)
- **Constraints**: `constraint!` only requires control when `type == :control`
- **Plotting**: Requesting `:control` in plot descriptions is ignored when `control_dimension(sol) == 0`
- **Initialization**: `initial_control(ocp, Float64[])` is accepted when `control_dimension(ocp) == 0`

### Fixed - 0.9.7

- **Serialization Round-Trip Coverage**: Added JSON/JLD2 round-trip tests for solutions with `control_dimension == 0`
- **Documentation Accuracy**: Updated docstrings for control-optional behavior (build/dynamics/objective/constraints/plotting/display)

## [0.9.6] - 2026-03-10

### Added

- **Dedicated Costate Time Grid**: Reintroduced independent `T_costate` time grid for costate trajectories
  - `build_solution` now accepts 4 independent time grids: `T_state`, `T_control`, `T_costate`, `T_path`
  - Costate can now use a different discretization from state (e.g., for symplectic integrators)
  - `MultipleTimeGridModel` extended to include `:costate` grid
  - `clean_component_symbols` updated to map `:costate` → `:costate` (own grid)
  - `time_grid(sol, :costate)` now returns the costate-specific grid
  - All tests passing (3324/3324)

- **Enhanced Serialization**: Multi-grid format now includes `time_grid_costate`
  - JSON/JLD export includes dedicated costate grid
  - Backward compatibility: files without `time_grid_costate` use `T_state` as fallback
  - Automatic format detection and conversion

- **Comprehensive Documentation**: Added detailed docstrings explaining time grid semantics
  - `build_solution`: 173 lines of detailed documentation on 4-grid system
  - `_serialize_solution`: 128 lines explaining serialization formats
  - `_discretize_all_components`: 41 lines on grid-component associations
  - Complete examples and usage patterns

### Changed

- **Time Grid Validation**: `time_grid` getter now accepts `:costate` for both `UnifiedTimeGridModel` and `MultipleTimeGridModel`
- **Legacy Signature**: `build_solution(ocp, T, X, U, v, P; ...)` now forwards to 4-grid version with `T_state = T_control = T_costate = T_path = T`
- **Plotting**: Costate now maps to its dedicated grid in `_map_to_time_grid_component`

### Fixed

- **Grid Optimization**: Solutions with identical grids automatically use `UnifiedTimeGridModel` for memory efficiency
- **Test Coverage**: All multi-grid tests updated to use 4-grid signature and verify costate grid independence

## [0.9.5] - 2026-03-09

### Fixed

- **Variable API Cleanup**: Removed redundant `variable(sol::AbstractSolution)` method
  - Eliminated potential semantic inconsistency between different AbstractSolution subtypes
  - Solution concrete type already provides specific method that returns `value(sol.variable)`
  - Test types like `DummySolution1DVar` now require explicit implementations
  - Improved API clarity - each AbstractSolution subtype must implement explicit `variable()` method
  - All tests pass (2941/2941) - no functional impact on users

### Changed

- **Internal Architecture**: Cleaner method dispatch for variable extraction
  - Removed generic fallback that could return inconsistent data types
  - Each solution type now has explicit, well-defined variable extraction behavior
  - Enhanced maintainability and reduced potential for type confusion

## [0.9.4] - 2026-03-09

### Changed

- **Code Formatting**: Applied JuliaFormatter across entire codebase
  - Consistent code style throughout all source files
  - Improved readability and maintainability
  - No functional changes - formatting only

- **Documentation**: Fixed formatting issues in documentation files
  - Resolved duplicate text in BREAKING.md
  - Cleaned up markdown formatting
  - Enhanced documentation consistency

### Fixed

- **Documentation Issues**: Resolved formatting inconsistencies
  - Fixed duplicate text in v0.9.2 section of BREAKING.md
  - Improved markdown structure and readability
  - Ensured consistent documentation style

## [0.9.3] - 2026-03-08

### Changed - v0.9.3

- **Testing Standards Overhaul**: Complete migration of all test files to CTModels testing standards
  - Replaced all `using` with `import` statements for proper module isolation
  - Added explicit Test macro imports (`@test`, `@testset`, `@test_throws`, etc.)
  - Qualified all function calls with module prefixes (`Test.`, `CTModels.`, etc.)
  - Structured tests hierarchically with "Abstract Types" and specific test sections
  - Added `VERBOSE` and `SHOWTIMING` constants from `Main.TestData` for configurable output
  - Included critical outer scope function redefinitions for TestRunner compatibility
  - Preserved all existing test logic and functionality (895 tests passing)

- **Test Suite Modernization**: Enhanced test organization and reliability
  - Updated `test/runtests.jl` with improved test discovery and execution
  - Migrated 22 OCP test files to new standards (`test/suite/ocp/test_*.jl`)
  - Improved test isolation and reduced namespace pollution
  - Enhanced test output formatting and timing information
  - Better integration with CTBase testing infrastructure

### Fixed - v0.9.3

- **Test Compatibility**: Resolved TestRunner integration issues
  - Fixed outer scope function redefinitions for proper test discovery
  - Eliminated namespace conflicts between test modules
  - Improved test execution reliability and reproducibility
  - Enhanced error reporting and debugging capabilities

### Test Coverage

- **Comprehensive Test Migration**: All 895 tests successfully migrated
  - OCP Components: 22 files completely refactored
  - Test execution time: 31.3s (full suite)
  - 100% backward compatibility maintained
  - Enhanced test reliability and maintainability

## [0.9.2] - 2026-03-05

### Added

- **Multi-Time-Grid System**: Complete implementation of multiple time grid support
  - New `UnifiedTimeGridModel` for single time grid solutions
  - New `MultipleTimeGridModel` for different time grids per component
  - New `time_grid_model()` getter function for accessing time grid models
  - Enhanced `time_grid()` function with component-specific access
  - Support for empty dual grids with `nothing` values

- **Enhanced Serialization**: Dual format support for backward compatibility
  - Legacy format preservation for existing solutions
  - New multi-grid format with component-specific time grids
  - `_serialize_solution()` function now exported for advanced usage
  - Automatic format detection and conversion

- **Component Symbol Cleaning**: Order-preserving component name normalization
  - `clean_component_symbols()` function preserves input order
  - Plural to singular conversion (`:states` → `:state`, `:controls` → `:control`)
  - Ambiguous term mapping (`:constraint` → `:path`, `:cons` → `:path`)
  - Duplicate removal while maintaining original sequence

- **Plotting Enhancements**: Multi-time-grid compatible plotting system
  - Component mapping for special plotting symbols (`:control_norm` → `:control`)
  - Path constraint plotting support (`:path_constraint` → `:state`)
  - Dual constraint plotting (`:dual_path_constraint` → `:dual`)
  - Robust error handling for invalid component specifications

### Changed - v0.9.2

- **Build Solution API**: Enhanced multi-grid support in `build_solution()`
  - Accepts separate time grids for state, control, costate, and dual components
  - Automatic conversion from `LinRange` to `Vector{Float64}` for compatibility
  - Improved error messages for mismatched grid and data sizes
  - Better type stability for `UnifiedTimeGridModel` operations

- **Exception Handling**: Improved error messages and formatting
  - `IncorrectArgument` exceptions with semicolon-separated named arguments
  - Better localization of errors with file, line, and function information
  - Actionable error messages with suggestions for fixes

### Fixed - v0.9.2

- **Type Stability**: Resolved type inference issues in multi-time-grid operations
  - `UnifiedTimeGridModel` operations are now fully type-stable
  - `MultipleTimeGridModel` handles Union return types gracefully
  - Proper type annotations for time grid getter functions

- **Data Grid Consistency**: Fixed bounds errors in multi-grid test cases
  - Corrected data matrix sizes to match corresponding time grids
  - Proper handling of different grid sizes in test scenarios
  - Improved interpolation for mismatched grid dimensions

### Test Coverage - v0.9.2

- **Comprehensive Test Suite**: 79 tests passing (100% success rate)
  - Time Grid Models: 10 tests
  - Component Symbol Cleaning: 15 tests
  - Build Solution with Multiple Grids: 14 tests
  - Time Grid Getters: 17 tests
  - Serialization with Multiple Grids: 9 tests
  - Backward Compatibility: 5 tests
  - Error Handling: 3 tests
  - Type Stability: 6 tests

## [0.9.1] - 2026-03-02

### Removed

- **Test Extras Cleanup**: Removed `test/extras/` directory and all experimental test files
  - Removed `test/extras/Project.toml`
  - Removed debugging scripts (`debug_stack.jl`)
  - Removed experimental dynamics tests (`dynamics.jl`)
  - Removed export/import tests (`export_import.jl`)
  - Removed plotting experiments (`plot_duals.jl`, `plot_manual.jl`, `plot_series.jl`, `plot_variable.jl`)
  - Removed utility tests (`print_model.jl`, `test_deepcopy_necessity.jl`, `test_jld2_roundtrip.jl`, `test_manual.jl`)
  - Updated `.gitignore` to reflect cleanup

### Changed

- **Repository Hygiene**: Cleaner test structure focusing on production test suite
  - All functionality is covered by the main test suite
  - Removed ~900 lines of experimental/debugging code
  - Improved maintainability and clarity

## [0.9.0-beta] - 2026-02-12

### Breaking

- **Module Renaming**: InitialGuess module renamed to Init for better API ergonomics
  - `InitialGuess` module → `Init` module
  - `OptimalControlPreInit` type → `PreInitialGuess` type
  - `AbstractOptimalControlPreInit` type → `AbstractPreInitialGuess` type
  - **Action Required**: Update imports and type references

### Changed

- **API Ergonomics**: Shorter, more intuitive module and type names
  - `CTModels.InitialGuess` → `CTModels.Init`
  - Improved developer experience with concise naming
  - Updated all documentation references

### Added

- **Module Organization**: Consolidated Init module structure
  - Reorganized under `src/Init/` directory
  - Updated exports and imports throughout codebase
  - All tests updated to use new naming (3146 tests passing)

### Migration Guide

```julia
# Before
using CTModels.InitialGuess
pre = CTModels.OptimalControlPreInit(...)

# After
using CTModels: Init  
pre = CTModels.PreInitialGuess(...)
```

## [0.8.2-beta] - 2026-02-12

### Changed

- **InitialGuess Architecture**: Refactored validation system following Single Responsibility Principle
  - `initial_guess()` is now pure construction (no validation)
  - `build_initial_guess()` centralises validation for ALL input types
  - Fixed validation hole: direct `AbstractInitialGuess` now properly validated
  - Internal builders (`_initial_guess_from_*`) return without validation
  - Updated docstrings to reflect construction/validation separation

### Added

- **Regression Tests**: Comprehensive test coverage for refactored validation
  - Tests for invalid direct InitialGuess detection
  - Tests for construction/validation separation
  - Tests for centralised validation in all branches
  - All 147 tests passing

### Fixed

- **Validation Gap**: Direct `AbstractInitialGuess` passed to `build_initial_guess`
  was not being validated, creating a potential runtime error source
- **Architecture**: Improved code organization with clear separation of concerns

## [0.8.1-beta] - 2026-02-10

### Changed

- **Project Configuration**: Updated GitHub workflows to use CTActions shared workflows
  - Coverage workflow now uses `control-toolbox/CTActions/.github/workflows/coverage.yml@main`
  - Documentation workflow now uses `control-toolbox/CTActions/.github/workflows/documentation.yml@main`
  - Improved consistency with other Control Toolbox projects

- **Repository Management**: Enhanced .gitignore configuration
  - Added `.agent/`, `.windsurf/`, and `.reports/` directories to gitignore
  - Cleaned up Git history by removing previously tracked temporary directories
  - Better separation between source code and development artifacts

### Fixed

- Removed development artifacts from Git tracking while preserving local files
- Improved repository hygiene and reduced noise in version control

## [0.8.0-beta] - 2026-02-04

### Breaking

- **Module Migration**: Major refactoring with modules migrated to CTSolvers
  - Moved modules: Options, Strategies, Orchestration, Optimization, Modelers, DOCP
  - Updated dependencies and compatibility requirements
  - Code cleanup and removal of migrated components
  - **Action Required**: Projects using migrated modules must update to CTSolvers

### Added

- **Complete Documentation Overhaul**: Modern documentation with CTBase.automatic_reference_documentation
  - Full API reference with automatic generation
  - Integrated extensions documentation (Plots, JSON, JLD2)
  - Comprehensive docstrings following project standards
  - Cross-references and improved navigation

- **Enhanced Extensions**: Better integration and usability
  - Export of `plot` and `plot!` from CTModelsPlots extension
  - Extensions now documented in main API reference
  - Improved developer experience

- **Rich Documentation**: New docstring for `build_model()` and other critical functions
  - Complete parameter documentation
  - Usage examples and best practices
  - Error handling documentation

### Changed

- **Code Quality**: Significant cleanup and optimization
  - Removed migrated module code
  - Updated imports and dependencies
  - Improved type stability and performance

- **Testing**: Comprehensive test suite
  - 3135 tests passing (100% success rate)
  - Full coverage of remaining functionality
  - Integration tests for extensions

### Fixed

- Documentation generation issues resolved
- Cross-reference warnings handled gracefully
- Extension integration improvements

## [0.7.1-beta] - 2026-01-22

### Added

- New `extract_solver_infos` function to extract convergence information from NLP solver execution statistics
- MadNLP extension (`CTModelsMadNLP`) for MadNLP-specific solver information extraction

### Changed

- Widened CTBase compatibility to support versions 0.16 and 0.17

## [0.7.0-beta] - 2026-01-22

### Changed

- Breaking change migration: CTModels 0.6.10 → 0.7.0-beta
- Widened CTBase compatibility from 0.17 to 0.16, 0.17

## [0.7.0] - 2026-01-18

### Changed

- Version bump to 0.7.0

---

## Version History

For older versions, see the [GitHub releases](https://github.com/control-toolbox/CTModels.jl/releases).

---

## Categories

- **Added** for new features
- **Changed** for changes in existing functionality
- **Deprecated** for soon-to-be removed features
- **Removed** for now removed features
- **Fixed** for any bug fixes
- **Security** in case of vulnerabilities
