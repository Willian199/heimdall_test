# Heimdall Test

> **Development status:** The package is under active development. Public APIs may change between minor versions. See the [changelog](CHANGELOG.md) for release notes.

Heimdall Test is an architecture testing package for Dart, inspired by ArchUnit. It parses source with `package:analyzer` and exposes the original AST, source locations, and dependencies to your rules.

## Features

- Import Dart projects or subtrees and keep analyzer AST nodes as the source of truth.
- Filter imported files with options such as `ExcludeTestsImportOption`, `IncludeLibraryImportOption`, and `ExcludeGeneratedDartImportOption`.
- Run fluent rules for files, type declarations, members, fields, methods, constructors, and executable code units.
- Check naming, paths, annotations, modifiers, parse errors, imports, exports, source snippets, public class/file conventions, and member usage.
- Resolve local dependencies across imports, exports, parts, barrel files, combinators, aliases, constructor calls, static calls, and visible types.
- Model layer rules with allowed access constraints.
- Model repeated path slices and detect cycles or cross-slice dependencies.
- Freeze existing findings so only new violations fail later test runs.
- Group reusable checks with plugins and execute them through `HeimdallRunner`.

See the [feature catalog](FEATURES.md) for the list of built-in rules.

## Quick Start

From the root of the project you want to test, add Heimdall and `test` as development dependencies.

```sh
dart pub add dev:heimdall_test dev:test
```

For a Flutter project that already uses `flutter_test`, run `flutter pub add dev:heimdall_test` and use `package:flutter_test/flutter_test.dart` in place of the `package:test` import below.

Save this example as `test/architecture/architecture_test.dart`:

```dart
import 'package:heimdall_test/heimdall_test.dart';
import 'package:test/test.dart';

void main() {
  test('repositories stay in data', () {
    final project = const HeimdallFileImporter().importPath();

    Heimdall.classes()
        .that()
        .haveTypeNameEndingWith('Repository')
        .should()
        .resideInPath('data/**')
        .check(project)
        .assertNoFindings();
  });
}
```

Run `dart test test/architecture/architecture_test.dart` or `flutter test test/architecture/architecture_test.dart` from the package root. A `UserRepository` in `lib/data/` passes. Moving it to `lib/domain/` produces a finding. If repositories are optional, see [Empty selections](#empty-selections).

### Run the example in this repository

The [example suite](example/heimdall_test_example.dart) tests Heimdall's own source code against eight architecture rules. Run it from the root of this repository.

```sh
dart test example/heimdall_test_example.dart
```

## Importing Source

`importPath('lib')` scans `lib/` recursively. The importer reads and parses each `.dart` file that passes your [import filters](#filtering-files-before-parsing). Rules run against these files using the syntax trees in `project.files`. Check `project.parseErrors` for syntax errors and run `dart analyze` for type errors.

The scan directory defaults to `lib/` and sets the base for [path patterns](#paths). To identify the owning package, the importer looks for the nearest `pubspec.yaml` in that directory or its parents. For example, importing `lib/src` can read the manifest at the repository root. When the scan enters a nested package, its own manifest supplies its name and language version.

Use `project.packageOf(file)` to find the package that owns a file. `project.packageName` and `project.packageRootPath` describe the package that owns the scan directory. Same-package `package:` URIs resolve from the owning package’s `lib/` directory. Import, export and part directives preserve their original URI text. For example, `target%20space.dart` resolves to `target space.dart`.

### Choosing libraries for type resolution

Rules can use SDK and dependency declarations to resolve types. These libraries stay outside the set of files checked by rules. By default, Heimdall uses `dart:core`, `dart:async`, `dart:collection` and `dart:typed_data`. Dependencies require an explicit selection.

To skip all SDK and dependency lookups for one import, use `importer.importPath('lib', const ReferenceImportOptions.none())`. This leaves the scan directory, file filters and local `pubspec.yaml` lookup unchanged. Types that depend on external declarations may remain unresolved.

| To select | Pass as the second argument to `importPath` |
| --- | --- |
| Only `dart:core` | `ReferenceImportOptions(sdkLibraries: ['dart:core'])` |
| One dependency library without the SDK | `ReferenceImportOptions(sdkLibraries: [], packageLibraries: ['package:collection/collection.dart'])` |
| All libraries in a dependency plus the default SDK libraries | `ReferenceImportOptions(packages: ['collection'])` |

The second argument replaces the importer's `referenceOptions` for that call. To reuse a selection across imports, set `referenceOptions` on `HeimdallFileImporter`.

**When files are read.** During import, Heimdall parses SDK entries and exact `packageLibraries` entries and registers their `part` paths. For `packages`, it records the package root without scanning the directory. The first content query for each library reads its entry and registers its parts. File changes before that query can affect the result. The project reuses each result, including missing libraries. [Import again](#reusing-an-imported-project) to refresh it.

**Custom paths.** Use `sdkPath` for an SDK installation or `sdkLibrariesPath` for a specific `libraries.json`. SDK source paths resolve from the manifest’s directory. Use `packageConfigPath` to replace the search for the nearest `.dart_tool/package_config.json`. Relative configuration paths start at the working directory. A missing explicit file fails the import only when the corresponding libraries are enabled.

### Filtering files before parsing

By default, the importer skips `.g.dart`, `.freezed.dart`, `.gr.dart`, `.gen.dart`, and `.mocks.dart`. Add custom exclusions with literal, non-empty, case-sensitive suffixes:

```dart
final filteredProject = HeimdallFileImporter(
  importOptions: [
    ExcludeGeneratedDartImportOption(
      additionalSuffixes: ['.custom.dart'],
    ),
  ],
).importPath();

expect(filteredProject.files.any((file) => file.relativePath.endsWith('.custom.dart')), isFalse);
```

| Import option | Effect |
| --- | --- |
| `IncludeLibraryImportOption()` | Includes only files under a `lib/` path segment |
| `ExcludeTestsImportOption()` | Excludes files under `test/` and files ending in `_test.dart` |
| `ExcludeGeneratedDartImportOption.defaults()` | Excludes the built-in generated suffixes |
| `ExcludeGeneratedDartImportOption(additionalSuffixes: [...])` | Excludes the built-in suffixes plus custom ones |
| `ExcludeDirectoriesImportOption(['build', '.dart_tool'])` | Skips named directory segments before traversing their contents |

Every configured filter must accept a file. Supplying `importOptions` replaces the default list. To keep the built-in suffixes alongside other filters, include either generated-file option from the table. An excluded file is never a rule subject, but an import pointing to it can still supply [dependency-path evidence](#excluded-and-missing-targets).

`ExcludeTestsImportOption` prunes `test/` directories before traversal. A custom `ImportOption.includes` receives absolute file paths. Implement `PackageRelativeImportOption` to filter by package-relative path or `DirectoryImportOption` to prune directories. The default configuration permits build directories.

### Reusing an imported project

Import once and pass the same project to multiple rules. By default, importing the same root with the same filter keys and reference options returns the cached snapshot. After editing source in the same process, call `HeimdallFileImporter.clearCache()` and import again, or use `HeimdallFileImporter(useCache: false)` to get a fresh snapshot on each call. Existing project objects still represent the earlier snapshot.

`HeimdallFile` stores physical content, paths and line offsets. `HeimdallSourceFile` exposes the parsed Dart AST, diagnostics, and declarations. `project.validationFiles` contains the selected physical snapshots. `project.files` exposes their associated Dart source models.

Declaration rules receive a `HeimdallDeclaration`. Each object retains its original analyzer `node` and owning source in `unit`, so custom predicates and conditions can use `item.name`, `item.sourcePath`, `item.relativePath`, and `item.line` without looking up the source file. Use `item.node` for analyzer-specific operations.

Member rules receive a `HeimdallMember` with an analyzer `node`, owning declaration in `owner`, and source location. Each field variable is a separate member. For `int x = 0, y = 0`, `project.membersOf(node)` returns both members and `project.memberOf(node, variable: variable)` selects one. For a single-variable field, method, or constructor, use `project.memberOf(node)`.

For an import, export or part directive, `targetUris` contains the written URI targets, including conditional alternatives. `project.resolveDirective(directive)` returns branch records that distinguish imported local files, paths outside the snapshot, external URIs, malformed URIs and named `part of` declarations. `resolvedTargets` preserves each imported branch's URI, path and canonical source model. File-level queries such as `file.resolvedImports(project)` use the same source snapshot.

## Paths

Diagnostics use the location supplied by the rule, usually an absolute source path. File and layer patterns use the scan-relative paths in the table below.

| Source file | Imported root | Path seen by rules |
| --- | --- | --- |
| `lib/data/user_repository.dart` | `lib/` (default) | `data/user_repository.dart` |
| `lib/data/user_repository.dart` | `.` | `lib/data/user_repository.dart` |
| `lib/features/login/login.dart` | `lib/features/` | `login/login.dart` |

Layer definitions use the same path patterns. Slice rules use captures to name groups of files.

### Common patterns

| Pattern | Meaning |
| --- | --- |
| `data` | A complete segment named `data` at any depth, equivalent to `..data..` |
| `data/**` | Everything below the root's `data/` folder |
| `**/data/**` | Files below a `data/` directory at any depth |
| `*` | Characters within one path segment |
| `**` | Characters across path segments |
| `..service..` | A segment named `service` anywhere in the path |
| `..data/service..` | The sequence `data/service` anywhere in the path |
| `/data/**/*impl.dart` | A `data/` folder at any depth, followed by a file ending in `impl.dart` |
| `features/(*)` | Feature names captured by slice rules |

A plain segment such as `data` matches at any depth. A plain pattern containing `/` or `.` must match the entire normalized path. Wildcards, ArchUnit-style `..` patterns and captures use their own matching rules.

Wildcard patterns match the entire normalized path. `*` stays within one segment, while `**` can cross `/`. `**/` permits zero or more directory levels. For example, `data/*.dart` accepts `data/user.dart` but excludes `data/models/user.dart`, while `data/**/*.dart` accepts both. A leading `/` on a wildcard pattern allows matching from any segment: `/data/**/*.dart` also accepts `features/login/data/user.dart`. Patterns are case-sensitive, separators and lexical `.`/`..` segments are normalized, and matching does not read the filesystem. Heimdall treats `?`, bracket classes and brace alternatives as literal text.

For `PathMatcher.pathMatches`, `(*)` requires one nonempty segment and `(**)` requires a nonempty sequence that may cross `/`. Slice capture uses a separate convention: a trailing `(*)` also selects that slice's descendants, so `features/(*)` works as a slice root even though it does not match `features/login/user.dart` in `PathMatcher.pathMatches`.

```dart
const path = 'features/login/data/user.dart';
expect(PathMatcher.pathMatches(path, 'data'), isTrue);
expect(PathMatcher.pathMatches('database/user.dart', 'data'), isFalse);
expect(PathMatcher.pathMatches(path, 'user.dart'), isFalse);
expect(PathMatcher.pathMatches(path, '**/user.dart'), isTrue);
```

## Rule Semantics

In the [Quick Start](#quick-start), `Heimdall.classes()` chooses the scope. The predicate after `.that()` selects repository types, and the condition after `.should()` requires them to live under `data/**`. Omitting `.that()` checks every item in the scope. `.check(project)` returns a report, and `.assertNoFindings()` enforces it in the test.

## Scopes

Choose the entry point for the kind of item or dependency policy you want to check.

| Entry point | Items checked |
| --- | --- |
| `Heimdall.files()` | Imported Dart source files |
| `Heimdall.classes()` | Classes, named mixin applications, enums, mixins, extensions, and extension types |
| `Heimdall.members()` | Fields, methods, and constructors |
| `Heimdall.fields()` | Individual field variables, including those sharing a declaration |
| `Heimdall.methods()` | Methods declared on types, including getters, setters and operators |
| `Heimdall.constructors()` | Explicit constructor declarations represented by a `ConstructorDeclaration` node |
| `Heimdall.codeUnits()` | The combined method and constructor scopes |
| `Heimdall.code()` | Built-in source hygiene rules |
| `Heimdall.dependencies()` | Built-in dependency policies |
| `Heimdall.layers()` | Layer architecture rules |
| `Heimdall.slices('features/(*)')` | Feature slice dependency rules |

## Type compatibility

Use `beAssignableTo('BlocBase<int>')` to accept any compatible class through `extends`, `implements` or `with`. External declarations require permission through `ReferenceImportOptions(packages: ['bloc'])`. The importer follows each parent in its own library, including ancestors hidden from the consumer.

| Scope | Compatibility check |
| --- | --- |
| Classes | `areAssignableTo` and `beAssignableTo` |
| Member owners | `areDeclaredInClassesAssignableTo` and `beDeclaredInClassesAssignableTo` |
| Files, classes and executable members | `receiveParameterAssignableTo` |
| Fields | `haveDeclaredFieldTypeAssignableTo` |
| Methods and getters | `haveReturnTypeAssignableTo` |

Use `fromPackage` to distinguish types with the same name. For example,
this rule selects classes compatible with the `BlocBase` declared by `bloc`,
including classes that inherit it through a local superclass.

```dart
final project = HeimdallFileImporter(
  referenceOptions: ReferenceImportOptions(packages: ['bloc']),
).importPath();

Heimdall.classes()
    .that()
    .areAssignableTo('BlocBase', fromPackage: 'bloc')
    .should()
    .resideInPath('blocs/**')
    .check(project)
    .assertNoFindings();
```

The filter applies to the outer target type. For `BlocBase<int>`, only `BlocBase` must come from `bloc`. Aliases and reexports can come from other packages. The filter keeps the normal visibility and reference permissions. An unresolved type or an SDK type cannot satisfy a package filter.

Both sides of the DSL accept the filter, including negative, grouped and name pattern variants. It also applies to type names in signatures, annotations, extension receivers, type references, dependencies by type name, constructors and static calls. With a package filter, a spelling alone is insufficient. `TypeResolution.textual` rejects `fromPackage`.

Every rule that accepts `fromPackage` also accepts `resolution`.

| Mode | What the rule checks |
| --- | --- |
| `TypeResolution.direct` | The resolved type, expanding aliases. Class and member-owner assignability also check immediate parents. |
| `TypeResolution.hierarchy` | The resolved type and its ancestors, with generic arguments substituted along the way. |
| `TypeResolution.textual` | Only names written in the source, without inference or lookup. A match can include an unresolved name. |

All `Assignable` rules default to `hierarchy`, including their name patterns. For other rules, exact names default to `direct`. Prefix, suffix and regular expression rules default to `textual`. To use a package filter with a textual pattern, choose a resolved mode explicitly, for example `extendTypeNameEndingWith('Cubit', resolution: TypeResolution.direct, fromPackage: 'bloc')`.

For signature checks, set `allowDynamicDowncast: false` to require static compatibility. Use `receiveParameterTypeName`, `haveDeclaredFieldTypeName` and `haveReturnType` to match names. Use `extend('BlocBase', resolution: TypeResolution.hierarchy)` to require an explicit `extends` on the selected class. From its superclass onward, the path can include interfaces and mixins. The same initial-clause rule applies to `implement` and `applyMixin`. The default mode checks direct relationships.

### Nullability in type queries

Exact type queries check each position independently. An unmarked name accepts either nullability, `?` requires a nullable type and `!` requires a non-nullable type.

| Query | Matches |
| --- | --- |
| `haveReturnType('String')` | Both `String` and `String?` |
| `haveReturnType('String!')` | Only `String` |
| `haveReturnType('List<String!>?')` | A nullable list of non-nullable strings |

Prefix, suffix and regular expression rules see the type name with its nullable suffixes intact. Use `haveReturnTypeNameEndingWith('Cubit?')` for a literal suffix or `haveReturnTypeNameMatching(RegExp(r'Cubit\??$'))` to accept both endings.

## Predicates

Predicates select which items reach a condition. For example, `.that().areInterfaces().should().beAbstract()` checks only declarations with the `interface` modifier.

### Custom predicates

Use the built-in predicates for individual modifiers, such as `.areInterfaces()`. A custom predicate can name a reusable combination, such as an abstract interface:

```dart
final isContract = HeimdallPredicate<HeimdallDeclaration>(
  'be an abstract interface',
  (declaration, _) => declaration.isAbstract && declaration.isInterface,
);

Heimdall.classes()
    .that()
    .satisfy(isContract)
    .should()
    .resideInPath('domain/**')
    .check(project)
    .assertNoFindings();
```

With the default import root, the selected interfaces must live under `lib/domain/`.

### File matchers

File matchers apply path patterns to files already imported.

| Matcher | Selection |
| --- | --- |
| `.resideInPath('data/**')` | Files matching one pattern |
| `.resideInAnyPath(['domain/**', 'application/**'])` | Files matching at least one pattern |
| `.resideInAllPaths(['features/**', '**/data/**'])` | Files matching every pattern, such as `features/login/data/model.dart` |

These methods are also available as conditions after `.should()`. Before `.should()`, a non-matching file is excluded from the selection. After `.should()`, a selected file that does not match produces a violation.

## Conditions

`Heimdall.files().should().haveAtMostOnePublicClass()` produces one finding per file with two or more public class declarations, at the second declaration. Named mixin applications count as classes. Enums, mixins, and extensions do not count toward this limit.

### Custom conditions

The evaluation callback of a `HeimdallCondition<T>` returns `HeimdallFindings<T>` with the evaluated `subject` and a `passed` flag. This condition checks for an explicit `final` or `sealed` modifier.

```dart
final isFinalOrSealed = HeimdallCondition<HeimdallDeclaration>(
  'be final or sealed',
  (declaration, _) => HeimdallFindings(
    subject: declaration,
    passed: declaration.isFinal || declaration.isSealed,
  ),
);

Heimdall.classes()
    .that()
    .haveTypeNameEndingWith('Dto')
    .should()
    .satisfy(isFinalOrSealed)
    .check(project)
    .assertNoFindings();
```

For example, `final class UserDto {}` passes and `class UserDto {}` produces a finding.

A failed condition produces a finding using its description and subject location. Supply `findings` when you need more specific diagnostics. Reusable predicates and conditions support `.not()`, `.and(...)`, and `.or(...)` outside the fluent builders.

## Combining Predicates and Conditions

Use `.and()` to require both criteria or `.or()` to accept either. Before `.should()`, the operators combine predicates. After `.should()`, they combine conditions. A chain groups criteria from left to right, so combining A, B and C with `.or()` followed by `.and()` means `(A or B) and C`.

```dart
Heimdall.classes()
    .that() // Select DTOs under data/.
    .resideInPath('data/**')
    .and()
    .haveTypeNameEndingWith('Dto')
    .should() // Require them to be final and public.
    .beFinal()
    .and()
    .bePublic()
    .check(project)
    .assertNoFindings();
```

Builder `.not()` negates the next predicate or condition. Prefer a directly negated method when available. The `no...` entry points invert the condition for every selected item.

## Layers

Conventional layers group imported files by path. This policy allows Domain to depend on itself, Application on itself and Domain, and Infrastructure on all three layers.

```dart
Heimdall.layers()
    .layer('Domain').definedBy(['domain/**'])
    .layer('Application').definedBy(['application/**'])
    .layer('Infrastructure').definedBy(['data/**'])
    .whereLayer('Domain').mayOnlyAccessItself()
    .whereLayer('Application').mayOnlyAccessLayers(['Application', 'Domain'])
    .whereLayer('Infrastructure').mayOnlyAccessLayers(['Infrastructure', 'Application', 'Domain'])
    .asRule()
    .check(project)
    .assertNoFindings();
```

Each conventional layer must match an imported file, even if the file contains only directives. Use `.layer('Optional').allowEmpty().definedBy(['optional/**'])` for an optional layer. Calling `.allowEmpty()` after `.asRule()` applies to the project selection and cannot make a layer optional.

### Access within the same layer

Include the current layer in an allowed-layer list to permit internal dependencies: `mayOnlyAccessLayers(['Application', 'Domain'])` allows `Application -> Application`. `mayOnlyAccessItself()` allows only internal access. `mayNotAccessItself()` forbids it. Incoming `Itself` variants restrict who can access the layer.

### Combining restrictions

`mayOnlyAccessLayers(...)` restricts outgoing dependencies. `mayOnlyBeAccessedByLayers(...)` restricts incoming dependencies. Their `mayNot...AnyLayer()` counterparts forbid all dependencies in that direction. Restrictions accumulate rather than replace earlier calls, so both ends must permit access.

### Dependency scope and findings

Only files in conventional layers act as sources. If conventional layer patterns overlap, the first matching definition assigns the file’s layer. For imported targets, Heimdall checks references to types, functions, values and extensions. Merely importing a file creates no layer violation for that target. A forbidden reference is reported at the directive that introduced it.

| Scope | Targets considered |
| --- | --- |
| `consideringOnlyDependenciesInLayers()` | Imported targets assigned to conventional layers plus excluded or missing local import paths matching dependency-path layers. Targets outside declared layers are ignored. |
| `consideringOnlyImportedDependencies()` (default) | Checks referenced imported targets. A reference to a target outside every declared layer produces a finding. |
| `consideringAllDependencies()` | Also checks paths to excluded or missing files inside the scan root without reading those files. Unmatched paths and forbidden layer access produce findings. |

### Excluded and missing targets

Here Domain is the only source layer. It may not import excluded or missing local targets under `l10n/` or ending in `.g.dart`. `Generated` is optional because Domain may have no such imports.

```dart
Heimdall.layers()
    .layer('Domain').definedBy(['domain/**'])
    .layer('Generated').allowEmpty().definedByDependencyPaths(['l10n/**', '**/*.g.dart'])
    .whereLayer('Generated').mayNotBeAccessedByAnyLayer()
    .consideringOnlyDependenciesInLayers()
    .asRule()
    .check(project)
    .assertNoFindings();
```

The written import URI is enough, even for an unused import. SDK and external package imports are outside this check.

Fallback also follows `export` directives through imported barrels. For example, `lib/domain/service.dart` imports `../api/transport.dart` and that barrel exports `../wire/envelope.g.dart`. With the default scan root, a dependency-path layer matching `wire/**` covers the excluded target. Heimdall combines `show` and `hide` along the route and drops routes that expose no possible public names. A local getter can shadow a reexported getter while leaving its setter visible, and vice versa. Equivalent routes to the same target are reported once per source import branch.

An open export can supply a route even when the target's symbols are unknown. The finding points to the original import and lists the URI chain, for example `../api/transport.dart -> ../wire/envelope.g.dart (import path fallback)`.

A dependency-path layer requires at least one matching dependency unless declared with `allowEmpty()`. Give it a unique name and use it only as a destination. Using it as a source, listing it among allowed incoming sources, or choosing the default imported-only scope throws `StateError` when the rule is checked.

## Feature Slices

Slices group files by a captured path segment. With the default import, `features/(*)` maps `lib/features/login/...` to the `login` slice.

Use `.shouldBeFreeOfCycles()` when one-way dependencies are acceptable. To restrict cross-feature dependencies to those pointing **to** the `shared` slice, use the isolation rule.

```dart
Heimdall.slices('features/(*)')
    .shouldNotDependOnEachOther(sharedSlices: ['shared'])
    .check(project)
    .assertNoFindings();
```

In this example `login -> shared` passes and `shared -> login` fails. Dependencies within one slice also pass. If the pattern matches no files, both slice rules pass with an empty graph.

Slice graphs include direct imports, exports, and parts. For imports through a facade, references also create edges to the slices declaring the used types or top-level values, even when the facade is outside the matching pattern. Merely exposing an unused declaration through an imported facade does not add that edge. Exported declarations are followed according to `show` and `hide` visibility.

## Built-In Checks

### Source hygiene

`Heimdall.code()` provides ready-made checks for parse errors, public-class organization, and public signatures using `dynamic`:

```dart
Heimdall.code().shouldParse().check(project).assertNoFindings();
Heimdall.code().shouldHaveAtMostOnePublicClassPerFile().check(project).assertNoFindings();

Heimdall.code()
    .publicSignaturesShouldNotUseDynamic(
      ignoredTypes: {'Map<String, dynamic>', 'List<dynamic>'},
      externalGenericTypeNames: ['Bloc', 'Cubit', 'Response'],
    )
    .check(project)
    .assertNoFindings();
```

Both arguments are optional. `ignoredTypes` matches written types, including nested occurrences and nullable forms. A bare `Map` exempts all its type arguments. Prefixes matter: `core.Map` and `Map` are distinct entries. For omitted generic arguments, the rule consults visible declarations and bounds, following prefixes, `show`/`hide`, and reexports. The importer's `referenceOptions` controls which SDK and package libraries may supply type information. `externalGenericTypeNames` flags omitted arguments on listed generics when lookup fails. Other types whose inference remains unknown produce no finding for that reason alone.

### Dependency policies

These rules check written import URIs, including unused imports and conditional branches. The first flags relative imports that traverse a parent directory. The second flags imports under `package:collection/src/`. Exports and parts are outside the scope of both rules.

```dart
Heimdall.dependencies()
    .noFilesShouldDependOnUpperDirectories()
    .check(project)
    .assertNoFindings();

Heimdall.dependencies()
    .noFilesShouldImportPackageSrc('collection')
    .check(project)
    .assertNoFindings();
```

## Rule Behavior

### Empty selections

By default, file, type and member rules report a finding when their scope is empty or their predicate selects nothing. The Quick Start therefore catches both a misplaced repository and a project with no repositories. If repositories are optional, add `.allowEmpty()` before `.check(project)` in that example. Existing repositories must still satisfy the path condition.

`.failOnEmpty(false)` provides the same setting on a rule or condition builder. `HeimdallConfiguration.failOnEmptySelection` controls this behavior globally.

### Reports and descriptions

`HeimdallReport.checkedCount` counts selected items, including those that pass. Layer and slice rules check the project once. Read `findings` to inspect violations or call `assertNoFindings()` to fail the test. Use `.as('description')` and `.because('reason')` to give the report context.

`or` and `anyOf` produce a single finding per item when all alternatives fail. Use `assertNoFindings(verbose: true)` to see each alternative's diagnostics. `and` and `allOf` report independent failures separately.

`HeimdallConfiguration.ignoredViolationPatterns` matches regular expressions against each formatted finding summary, including its location when available. A match hides the whole finding. When a frozen group of alternatives gains a new cause, the report includes the group again.

## Freezing Known Violations

When the baseline file is missing, the default writable check creates it and **still reports the current violations**. On the next run, matching occurrences are suppressed. A new occurrence fails the assertion and is never added automatically. Relative `storePath` values resolve from the working directory.

```dart
Heimdall.classes()
    .should()
    .beFinal()
    .freeze(storePath: '.heimdall/final_classes.json')
    .check(project)
    .assertNoFindings();
```

The default `FreezeAlgorithm.tokens` ignores line/column shifts, comments and whitespace between Dart tokens. It preserves literal contents and compares declaration headers rather than entire bodies. Identity comes from the source text and AST captured during import. Checking the same snapshot reuses both.

Choose the algorithm separately for each frozen rule:

| Algorithm | Compared information | Use when |
| --- | --- | --- |
| `exactLocation` | File, message, line and column | Position changes should produce new findings |
| `ignoreLocation` | File and message | A broad diagnostic-level match is sufficient |
| `sourceLine` | File, message and trimmed source line | Line movement and indentation should be tolerated |
| `tokens` | File, message and relevant Dart tokens | Formatting and unrelated declaration body edits should be tolerated |
| `structural` | File, message, enclosing symbols and relevant expression/target | Declaration or member identity should survive header and body edits |

Structural matching distinguishes owning classes, members, getters, setters, and constructors. Expression findings also compare expression tokens. Renaming a symbol or moving it to another file normally creates a new identity. Broader modes can accept an identical replacement in the same file. Every mode preserves occurrence counts.

Read-only mode never writes and fails if the baseline is missing. Pruning requires the same scan root, no parse errors, and no active global ignore patterns. The default `pruneResolved` also requires every originally scanned file. `pruneMissingFiles` trusts the importer, treats absent or filtered files as removed, and refreshes the saved scope. Blocked updates emit a warning and preserve the baseline. Keep the rule selection consistent when pruning.

For token comparisons, `ignoreComments: false` includes comments attached to relevant tokens, including documentation. Set `ignoreWhitespace: false` to include whitespace between tokens. Annotations remain part of token identities. These options do not affect `exactLocation`, `ignoreLocation` or `sourceLine`.

**Breaking change:** Missing or invalid source context now defaults to `FreezeIdentityFallback.ignoreLocation`, comparing file, diagnostic and occurrence count without line or column. Set `onMissingIdentity: FreezeIdentityFallback.exactLocation` to retain the previous position-based fallback, or choose `FreezeIdentityFallback.fail` to require the selected strategy. Regenerate existing baselines.

Declaration locations start after documentation and annotations. A single parameter on its own line provides syntax context without a column. Comment positions and ambiguous lines do not identify syntax for freezing.

An `identityProvider` can replace the message with a stable `diagnosticId`, supply a `symbolId` for the owner, or replace the inferred expression target with a `targetId`. Supplied IDs must be nonempty. Returning null uses source inference. Here the file path already distinguishes files, so a stable ID can identify the public-class-count diagnostic within each file.

```dart
final customRule = Heimdall.files().should().haveAtMostOnePublicClass();
final frozen = customRule.freeze(
  storePath: '.heimdall/custom.json',
  ruleId: 'public-class-count',
  algorithm: FreezeAlgorithm.tokens,
  algorithmsByDiagnostic: {'file.multiplePublicClasses': FreezeAlgorithm.structural},
  identityProvider: (finding, project) => const FreezeIdentity(
    diagnosticId: 'file.multiplePublicClasses',
    symbolId: 'file',
  ),
  identityVersion: '1',
);
frozen.check(project).assertNoFindings();
```

Custom providers must be deterministic and require an explicit `identityVersion`. Change that version whenever provider logic changes. Diagnostic overrides take precedence over the rule's algorithm. Each store records its rule ID and identity settings, rejecting mismatches without overwriting data. Checks skip writes when the baseline is unchanged. Run at most one writer per store at a time.

To use another backend, pass a `FreezeBaselineStore` through `store` in place of `storePath`. Its `read()` returns serialized JSON or null, and `write(content)` replaces the stored contents. Matching, validation and pruning work the same way. The default file backend, `JsonFileFreezeStore`, uses atomic replacement.

Commit a reviewed baseline to share it with the team. Version 1 stores finding paths relative to the imported root with `/`: importing `lib` stores `legacy.dart`, while importing the package directory stores `lib/legacy.dart`. The scan root is recorded separately relative to the package (`lib` or `.`), and participates in every identity. Moving a checkout between Windows, macOS and Linux keeps the same JSON. Changing the imported root produces new findings and leaves the original baseline intact. Neither finding paths nor scope metadata store absolute checkout paths. Console reports preserve absolute source locations with line and column when available, so editors can open the source directly. Paths inside message text retain their meaning relative to the imported root.

Custom finding paths may be relative to the imported root, `file:` URIs, or absolute paths within that root. Project-level findings may point at the package directory. Windows imports resolve the scan directory before discovery so `lib` and `LIB` share the same source spelling. Unambiguous case aliases reuse imported source paths, while distinct case-sensitive file names remain distinct. Use one store per independently checked rule and a stable `ruleId` to detect accidental reuse.

## Plugins

Plugins group reusable, named checks. Define the plugin class at library scope:

```dart
final class ArchitecturePlugin implements HeimdallRulePlugin {
  @override
  String get name => 'architecture';

  @override
  Iterable<PluginRule> rules() => [
    PluginRule(
      'code parses',
      (project) => Heimdall.code().shouldParse().check(project),
    ),
  ];
}
```

Run its checks inside the test:

```dart
final reports = HeimdallRunner([ArchitecturePlugin()]).run(project);

for (final report in reports) {
  report.assertNoFindings();
}
```
