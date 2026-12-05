# Heimdall.layers() and Heimdall.slices(...)

## Layers method catalog

- `heimdallLayers`
- `layer`
- `allowEmpty`
- `definedBy`
- `definedByDependencyPaths`
- `consideringOnlyDependenciesInLayers`
- `consideringOnlyImportedDependencies`
- `consideringAllDependencies`
- `whereLayer`
- `mayOnlyAccessLayers`
- `mayOnlyAccessItself`
- `mayNotAccessItself`
- `mayNotAccessAnyLayer`
- `mayOnlyBeAccessedByLayers`
- `mayOnlyBeAccessedByItself`
- `mayNotBeAccessedByItself`
- `mayNotBeAccessedByAnyLayer`
- `asRule`

## Slices method catalog

- `shouldBeFreeOfCycles`
- `shouldNotDependOnEachOther`

## Usage

Use layers for named areas with explicit allowed access, and slices for repeated areas such as features. Paths below assume `importPath()`.

```dart
Heimdall.layers()
    .layer('Domain').definedBy(['src/domain/**'])
    .layer('Application').definedBy(['src/application/**'])
    .layer('Data').definedBy(['data/**'])
    .whereLayer('Domain').mayOnlyAccessItself()
    .whereLayer('Application').mayOnlyAccessLayers(['Application', 'Domain'])
    .whereLayer('Data').mayOnlyAccessLayers(['Data', 'Domain', 'Application'])
    .asRule()
    .check(project)
    .assertNoFindings();

Heimdall.slices('src/features/(*)')
    .shouldBeFreeOfCycles()
    .check(project)
    .assertNoFindings();
```

In this example, Domain cannot access other layers, Application can access Domain, and Data can access Domain and Application. The layer patterns assign files to those named areas.

Each layer permits internal dependencies. `mayNotAccessAnyLayer()` also forbids access within the selected layer; use `mayOnlyAccessItself()` when internal access should remain allowed.

Layer checks consider imported targets by default. `consideringOnlyImportedDependencies()` restores this scope. `consideringOnlyDependenciesInLayers()` checks imported targets assigned to conventional layers and non-imported local import paths matching dependency-path layers. It ignores targets outside declared layers, so catch-all layers are unnecessary. `consideringAllDependencies()` also checks non-imported local import paths and reports undeclared targets. Both fallback modes stay inside the initial import root without reading or parsing destinations.

Define fallback destinations with `.layer('Generated').definedByDependencyPaths(['**/*.g.dart'])`. Already imported targets never belong to these layers. In `consideringAllDependencies()`, an unmatched eligible target inside the root produces an undeclared-layer finding, even without explicit restrictions or fallback definitions; `consideringOnlyDependenciesInLayers()` ignores it. Targets outside the root, SDK imports and external packages are ignored by fallback. An unused import can produce a fallback finding, whereas imported targets retain actual-use analysis. Conventional and dependency-path definitions remain separate, with unique names across both kinds.

Fallback follows transitive exports in imported barrels, combining import/export `show`/`hide` and excluding locally shadowed namespace entries. Read and write entries are separate: a local getter does not hide a reexported setter, and vice versa. Routes exposing no possible public names are ignored. Open exports and unused barrel imports still provide path evidence; no symbol usage or missing declaration is inferred. Only imported barrels are traversed, without reading missing targets. Diagnostics point to the original import and include the URI route. Cycles terminate; equivalent routes to the same final target are deduplicated per source import branch, while distinct missing targets remain separate. Imported final targets retain actual-use analysis.

Fallback layers require at least one eligible dependency unless `.allowEmpty()` precedes `definedByDependencyPaths`. Permitted dependencies also fill the layer. They only support destination roles: use existing incoming constraints such as `.whereLayer('Generated').mayOnlyBeAccessedByLayers(['Presentation'])`, or list them as targets of conventional layers' outgoing constraints. Outgoing constraints on fallback layers, incoming lists using them as sources, their `Itself` restrictions, and scopes other than `consideringAllDependencies()` or `consideringOnlyDependenciesInLayers()` throw `StateError` at check time. `allowEmpty()` does not suppress configuration errors or undeclared-layer findings in the broad scope.

Each defined layer must match at least one imported file. An unmatched required layer produces a finding alongside dependency violations. For an explicitly optional layer, use `.layer('Optional').allowEmpty().definedBy(['optional/**'])`. The rule-level `allowEmpty()` after `asRule()` does not disable this check. Files without declarations count as matches. `definedBy()` copies the patterns and registers the layer name once. A duplicate registration throws `ArgumentError`; supply all of a layer's patterns in one call and use `whereLayer()` to add access rules.

`asRule()` returns `HeimdallRule<HeimdallProject>`. The project is checked once, so the report's `checkedCount` is `1`.

`(*)` captures one segment as the slice name. For example, `src/features/login/page.dart` belongs to the `login` slice. `shouldBeFreeOfCycles()` checks for dependency cycles between those slices. For feature isolation with explicit shared slices, see [Heimdall.dependencies()](dependencies.md).

Replace the layer names, allowed access, and paths with your project's architecture. Conventional dependency analysis requires imported targets; the explicit broad scope can use import-path evidence for missing or excluded targets within the root.
