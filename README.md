# Heimdall Test

> **Development status:** The package is under active development. Public APIs may change between minor versions. See the [changelog](CHANGELOG.md) for release notes.

Heimdall Test is an AST-first architecture testing package for Dart, inspired by ArchUnit. It imports Dart source files with `package:analyzer`, retains the original AST nodes alongside source and dependency metadata in project models, and lets tests describe executable rules about files, type declarations, members, dependencies, layers, and feature slices.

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

## Quick Start

Add the development dependencies:

```sh
dart pub add --dev heimdall_test
```

For a Flutter app, use `flutter pub add --dev heimdall_test` instead.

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

Run `dart test test/architecture/architecture_test.dart` or `flutter test test/architecture/architecture_test.dart` from the package root. The rule selects types whose names end in `Repository` and requires them to live under `lib/data/`. Adjust paths and naming conventions to your app.

## Importing Source

`HeimdallFileImporter` recursively discovers `.dart` files under the supplied root, applies import options, and parses the remaining files with the analyzer. It returns a `HeimdallProject` containing the files, declarations, members, and dependency directives used by the rules. Importing parses source without requiring a build or full semantic resolution.

```dart
final project = const HeimdallFileImporter().importPath();

expect(project.files, isNotEmpty);
expect(project.parseErrors, isEmpty);
```

The default root is `lib/`. Pass another directory to `importPath(...)` to change the source tree being checked. All rule paths are relative to that root, as explained in [Paths](#paths).

A recursive scan can include nested packages. Each file uses its own package name and SDK language version, and same-package `package:` URIs resolve from that package's `lib/` directory. `project.packageOf(file)` exposes this metadata; `project.packageName` and `project.packageRootPath` describe the primary package. Rule paths remain relative to the scan root.

Import/export/part paths are URIs. For example, `import 'target%20space.dart';` resolves the file `target space.dart`; dependency metadata keeps the original URI text.

### Filtering files before parsing

By default, the importer skips `.g.dart`, `.freezed.dart`, `.gr.dart`, `.gen.dart`, and `.mocks.dart`. Add custom exclusions with literal, non-empty, case-sensitive suffixes:

```dart
final project = HeimdallFileImporter(
  importOptions: [
    ExcludeGeneratedDartImportOption(
      additionalSuffixes: ['.generated.dart', '.custom.dart'],
    ),
  ],
).importPath();

expect(project.parseErrors, isEmpty);
```

| Import option | Effect |
| --- | --- |
| `IncludeLibraryImportOption()` | Includes only files under a `lib/` path segment |
| `ExcludeTestsImportOption()` | Excludes files under `test/` and files ending in `_test.dart` |
| `ExcludeGeneratedDartImportOption.defaults()` | Excludes the built-in generated suffixes |
| `ExcludeGeneratedDartImportOption(additionalSuffixes: [...])` | Excludes the built-in suffixes plus custom ones |
| `ExcludeDirectoriesImportOption(['build', '.dart_tool'])` | Skips named directory segments before traversing their contents |

A file must pass every configured import option. Supplying `importOptions` replaces the default list, so include `const ExcludeGeneratedDartImportOption.defaults()` when you want to retain that exclusion alongside other filters. Excluded files are not parsed or available to any rule; predicate filters, introduced below, select from files that have already been imported.

`ExcludeTestsImportOption` also prunes `test/` directories. Custom file predicates continue receiving only absolute file paths; implement `DirectoryImportOption` to control directory traversal separately. No build directory is excluded by default.

### Reusing an imported project

Import once and pass the same project to multiple rules. The importer also caches snapshots by root path and configuration. If source files change within the same process, call `HeimdallFileImporter.clearCache()` or use `HeimdallFileImporter(useCache: false)` to obtain a fresh snapshot.

Syntax, namespaces and reference-library caches belong to the imported project. The public `dynamic` signature rule reuses those indexes and creates inference state for each declaration evaluation; keeping or reusing a rule does not retain previously checked projects. With `useCache: false`, the importer skips both cache lookup and cache-key evaluation.

Declaration rules receive `HeimdallDeclaration` directly. Each object retains its original analyzer `node` and its owning `file`, so custom predicates and conditions can use `item.name`, `item.sourcePath`, `item.relativePath`, and `item.line` without looking up the source file. Use `item.node` for analyzer-specific operations, such as `item.node is ClassDeclaration` or visiting the AST. Declarations from the same file share one `HeimdallSourceFile`, and all declaration selections in a project reuse the same declaration objects.

Member rules receive `HeimdallMember`, which retains its analyzer `node` and owning `declaration`. Use `item.node` for analyzer-specific member APIs and `item.sourcePath`, `item.relativePath`, or `item.location` for imported source metadata. `project.memberOf(node)` returns the same member object on repeated queries.

Directive nodes expose syntax such as `targetUri`, `targetUris`, and `line`. Resolve a directive with `project.dependencyOf(directive)` to read its `originPath`, `targetFile`, `targetFiles`, and `resolvedTargets`. Resolution belongs to that project, so sharing parsed files between projects does not share target resolution. File-level resolution queries now take the project explicitly, for example `file.resolvedImports(project)` and `file.unresolvedLocalImports(project)`.

## Paths

Rule and condition checks preserve the locations supplied by evaluators. Built-in findings use the imported source's absolute path where available. Ignore patterns match the finding text with that location.

`importPath()` reads `lib/` by default. Rule patterns match paths relative to the imported root:

| Source file | Imported root | Path seen by rules |
| --- | --- | --- |
| `lib/data/user_repository.dart` | `lib/` (default) | `data/user_repository.dart` |
| `lib/data/user_repository.dart` | `.` | `lib/data/user_repository.dart` |
| `lib/features/login/login.dart` | `lib/features/` | `login/login.dart` |

Use `data/**` for all files below `lib/data/` with the default import. Layers use the same path matching. Slices use `(*)` to capture a path segment as a slice name.

### Common patterns

| Pattern | Meaning |
| --- | --- |
| `data` | A complete segment named `data` at any depth, equivalent to `..data..` |
| `data/**` | Everything below the root's `data/` folder |
| `**/data/**` | A `data/` folder at any depth and its descendants |
| `*` | Characters within one path segment |
| `**` | Characters across path segments |
| `..service..` | A segment named `service` anywhere in the path |
| `..data/service..` | The sequence `data/service` anywhere in the path |
| `/data/**/*impl.dart` | A `data/` folder at any depth, followed by a file ending in `impl.dart` |
| `features/(*)` | Feature names captured by slice rules |

Matching first normalizes both arguments and then follows the pattern's syntax:

- A simple pattern without `/`, `.` or `*` uses `contains` on the list of path segments. `data` matches a complete segment named `data` at any depth, like `..data..`: it accepts `data/user.dart`, `features/login/data/user.dart`, `features/login/data` and `data`. It excludes `database/user.dart` and `metadata.dart`, because neither has a segment equal to `data`. For files below a `data/` directory at any depth, `**/data/**` expresses that directory selection explicitly.
- A plain pattern containing `/` or `.` requires equality with the entire normalized path. `data/repository` matches only `data/repository`, and `user.dart` matches only `user.dart`; neither selects nested files. Sharing the first path segment does not change this rule.
- Wildcards, ArchUnit-style `..` patterns and captures use their own rules, taking precedence over plain matching. Use `data/**` for descendants of the root's `data/` directory, `**/data/repository/**` for descendants of that directory sequence at any depth, `..data..` for a complete segment named `data` anywhere, and `**/user.dart` for that complete file name at any depth.

Wildcard patterns match the entire normalized path. `*` stays within one segment, while `**` can cross `/`; `**/` permits zero or more directory levels. For example, `data/*.dart` accepts `data/user.dart` but excludes `data/models/user.dart`, while `data/**/*.dart` accepts both. A leading `/` on a wildcard pattern allows matching from any segment: `/data/**/*.dart` also accepts `features/login/data/user.dart`. Patterns are case-sensitive, separators and lexical `.`/`..` segments are normalized, and matching does not read the filesystem. These are custom patterns; `?`, bracket classes and brace alternatives have no special meaning.

For `pathMatches`, `(*)` requires one nonempty segment and `(**)` requires a nonempty sequence that may cross `/`. Slice capture uses a separate convention: a trailing `(*)` also selects that slice's descendants, so `features/(*)` works as a slice root even though it does not match `features/login/user.dart` in `pathMatches`.

```dart
expect(pathMatches('features/login/data/user.dart', 'data'), isTrue);
expect(pathMatches('database/user.dart', 'data'), isFalse);
expect(pathMatches('metadata.dart', 'data'), isFalse);
expect(pathMatches('database/user.dart', '..data..'), isFalse);
expect(pathMatches('data/repository', 'data/repository'), isTrue);
expect(pathMatches('data/repository/user_repository.dart', 'data/repository'), isFalse);
expect(pathMatches('features/login/data/repository/user_repository.dart', 'data/repository'), isFalse);
expect(pathMatches('features/login/data/repository/user_repository.dart', '**/data/repository/**'), isTrue);
expect(pathMatches('user.dart', 'user.dart'), isTrue);
expect(pathMatches('domain/user.dart', 'user.dart'), isFalse);
expect(pathMatches('domain/user.dart', '**/user.dart'), isTrue);
expect(pathMatches('domain/other_user.dart', 'user.dart'), isFalse);
expect(pathMatches('domain/other_user.dart', '**/user.dart'), isFalse);
expect(pathMatches('data/user_repository.dart', 'data/**'), isTrue);
expect(pathMatches('features/login/data/repository.dart', '**/data/**'), isTrue);
expect(pathMatches('data/repositories/user_repository.dart', 'data/repositories'), isFalse);
```

## Rule Semantics

The usual flow is:

1. Import a project or source subtree with `HeimdallFileImporter`.
2. Choose a rule entry point with `Heimdall.classes()`, `files()`, `methods()`, `dependencies()`, `layers()`, or another scope.
3. Optionally select candidates with `.that()`.
4. Assert what the selected items should satisfy with `.should()`.
5. Run `.check(project)` and call `.assertNoFindings()` in a test.

A fluent rule has three parts: its entry point chooses the **scope**, a **predicate** selects which items are checked, and a **condition** states what those items must satisfy. `.that()` starts predicate selection; `.should()` starts condition validation. Without `.that()`, the rule checks every item in its scope.

```dart
final project = const HeimdallFileImporter().importPath();

Heimdall.classes() // scope: all imported type declarations
    .that() // optional predicates: select candidates
    .arePublic()
    .should() // conditions: validate selected candidates
    .beFinal()
    .check(project)
    .assertNoFindings();
```

This rule requires public type declarations to be final. `.check(project)` evaluates the rule and returns a report; `.assertNoFindings()` fails the test if the report contains violations.

## Scopes

The scope determines which imported items are available to a rule. For example, `Heimdall.files()` makes imported source files available to the check:

```dart
final project = const HeimdallFileImporter().importPath();

Heimdall.files()
    .should()
    .haveNoParseErrors()
    .check(project)
    .assertNoFindings();
```

Choose the entry point for the kind of item you want to check:

| Entry point | Items checked |
| --- | --- |
| `Heimdall.files()` | Imported Dart source files |
| `Heimdall.classes()` | Classes, enums, mixins, extensions, and extension types |
| `Heimdall.members()` | Fields, methods, and constructors |
| `Heimdall.fields()` | Fields |
| `Heimdall.methods()` | Methods |
| `Heimdall.constructors()` | Constructors |
| `Heimdall.codeUnits()` | Methods and constructors |
| `Heimdall.code()` | Built-in source hygiene rules |
| `Heimdall.dependencies()` | Built-in dependency policies |
| `Heimdall.layers()` | Layer architecture rules |
| `Heimdall.slices('features/(*)')` | Feature slice dependency rules |

## Predicates

Predicates filter the chosen scope through `.that()`. Only matching items reach the conditions.

```dart
final project = const HeimdallFileImporter().importPath();

Heimdall.classes()
    .that()
    .areInterfaces()
    .should()
    .beAbstract()
    .check(project)
    .assertNoFindings();
```

Here, `.areInterfaces()` selects interface declarations. `.beAbstract()` checks that the selected interfaces are abstract; other declarations are not selected.

### Custom predicates

Use the built-in predicates for individual modifiers, such as `.areInterfaces()`. A custom predicate can name a reusable combination, such as an abstract interface:

```dart
final isContract = HeimdallPredicate<CompilationUnitMember>(
  'be an abstract interface',
  (declaration, _) => declaration.isAbstract && declaration.isInterface,
);
```

Use `.that().satisfy(isContract)` to select matching declarations.

### File matchers

File matchers operate on paths and properties of already imported files. This rule selects files in either `domain/` or `application/` and checks that they parse:

```dart
final project = const HeimdallFileImporter().importPath();

Heimdall.files()
    .that()
    .resideInAnyPath(['domain/**', 'application/**'])
    .should()
    .haveNoParseErrors()
    .check(project)
    .assertNoFindings();
```

| Matcher | Selection |
| --- | --- |
| `.resideInPath('data/**')` | Files matching one pattern |
| `.resideInAnyPath(['domain/**', 'application/**'])` | Files matching at least one pattern |
| `.resideInAllPaths(['features/**', '**/data/**'])` | Files matching every pattern, such as `features/login/data/model.dart` |

These methods are also available as conditions after `.should()`. Before `.should()`, a non-matching file is excluded from the selection; after `.should()`, a selected file that does not match produces a violation.

## Conditions

Conditions validate the items selected by the predicates. Start validation with `.should()`, then evaluate the rule with `.check(project)` and enforce its result with `.assertNoFindings()`.

```dart
final project = const HeimdallFileImporter().importPath();

Heimdall.files()
    .should()
    .haveAtMostOnePublicClass()
    .check(project)
    .assertNoFindings();
```

Here, `.haveAtMostOnePublicClass()` is the condition. There is no predicate, so every imported file is checked. A file declaring more than one public class produces a violation.

### Custom conditions

`HeimdallCondition<T>` returns a `HeimdallFindings` with the evaluated `subject` and a `passed` result. This condition accepts either `final` or `sealed` declarations:

```dart
final isFinalOrSealed = HeimdallCondition<CompilationUnitMember>(
  'be final or sealed',
  (declaration, _) => HeimdallFindings(
    subject: declaration,
    passed: declaration.isFinal || declaration.isSealed,
  ),
);
```

Use `.should().satisfy(isFinalOrSealed)` to validate selected declarations.

A failed condition produces a finding using its description and subject location. Supply `findings` when you need more specific diagnostics. Reusable predicates and conditions support `.not()`, `.and(...)`, and `.or(...)` outside the fluent builders.

## Combining Predicates and Conditions

Use `.and()` to require both criteria or `.or()` to accept either. Before `.should()`, these operators combine selection predicates; after `.should()`, they combine validation conditions.

```dart
final project = const HeimdallFileImporter().importPath();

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

Only declarations matching both predicates are checked. Each selected declaration must satisfy both conditions. Replacing either `.and()` with `.or()` changes that pair to accept either criterion.

Builder `.not()` negates the next predicate or condition; prefer a directly negated method when available. The `no...` entry points invert the condition for every selected item.

## Layers

Layers group declarations by source path. A dependency `Application -> Domain` means that a declaration in Application uses an imported declaration from Domain, such as `UserService` using `User`.

Use `.whereLayer('Application').mayOnlyAccessLayers(...)` to restrict the destinations Application can depend on. Use `.whereLayer('Domain').mayOnlyBeAccessedByLayers(...)` to restrict the sources that can depend on Domain. Each method checks one direction; restricting Application's dependencies does not restrict who can depend on Application.

With the default importer, paths are relative to `lib/`. This example permits dependencies within each layer and these dependencies between layers: `Application -> Domain`, `Infrastructure -> Application`, and `Infrastructure -> Domain`:

```dart
final project = const HeimdallFileImporter().importPath();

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

Every defined layer must match at least one imported file. An unmatched layer produces a finding naming the layer, its patterns and the imported root, even if other layers match. `check(project)` returns these findings alongside dependency violations; `assertNoFindings()` fails the test.

For an explicitly optional layer, call `allowEmpty()` before `definedBy`:

```dart
Heimdall.layers()
    .layer('Domain').definedBy(['domain/**'])
    .layer('Infrastructure').allowEmpty().definedBy(['data/**'])
    .asRule()
    .check(project)
    .assertNoFindings();
```

Only Infrastructure may be empty in this example. Its dependency constraints still apply when files exist. Matching uses imported files, including files with only exports or no declarations. At least one pattern must match; overlapping patterns may match the same file while declaration assignment still follows the first matching layer. Calling `allowEmpty()` after `asRule()` does not permit an individual required layer to be empty.

### Access within the same layer

"Itself" means the selected layer. For example, `lib/domain/user.dart` using `UserId` imported from `lib/domain/user_id.dart` creates a `Domain -> Domain` dependency. `mayOnlyAccessItself()` permits that dependency; `mayNotAccessItself()` rejects it.

Allowed-layer lists must include the selected layer's name to permit internal dependencies. For example, `.whereLayer('Application').mayOnlyAccessLayers(['Domain'])` rejects `Application -> Application`, while `mayOnlyAccessLayers(['Application', 'Domain'])` permits it.

The table below assumes `.whereLayer('Domain')`. Each row describes the restriction added by that method; all other applicable restrictions still apply.

| Method | Restriction |
| --- | --- |
| `mayOnlyAccessLayers(['Domain', 'Application'])` | Domain can depend only on Domain and Application. Rejects `Domain -> Infrastructure`. |
| `mayOnlyAccessItself()` | Domain can depend only on Domain. Rejects `Domain -> Application` and `Domain -> Infrastructure`. |
| `mayNotAccessItself()` | Rejects `Domain -> Domain`. Adds no restriction on dependencies to other declared layers. |
| `mayNotAccessAnyLayer()` | Domain cannot depend on any declared layer, including Domain. |
| `mayOnlyBeAccessedByLayers(['Domain', 'Application'])` | Only Domain and Application can depend on Domain. Rejects `Infrastructure -> Domain`. |
| `mayOnlyBeAccessedByItself()` | Only Domain can depend on Domain. Rejects `Application -> Domain` and `Infrastructure -> Domain`. |
| `mayNotBeAccessedByItself()` | Rejects `Domain -> Domain`. Adds no restriction on dependencies from other declared layers. |
| `mayNotBeAccessedByAnyLayer()` | No declared layer can depend on Domain, including Domain itself. |

The two `mayNot...Itself()` methods reject the same internal dependencies. The two `mayOnly...Itself()` methods differ: `mayOnlyAccessItself()` prevents Domain from using other layers, while `mayOnlyBeAccessedByItself()` prevents other layers from using Domain. None of these methods requires a dependency to exist.

### Combining restrictions

Each call adds a restriction. A dependency passes only when it satisfies every restriction on its source and destination. For example, allowing `Application -> Domain` in Application's list is insufficient if Domain uses `mayOnlyBeAccessedByItself()`.

Later calls do not replace earlier ones. Adding `mayOnlyAccessItself()` after `mayNotAccessAnyLayer()` still rejects internal dependencies. To allow both internal access and access to Domain, use `.whereLayer('Application').mayOnlyAccessLayers(['Application', 'Domain'])` as one restriction.

### Dependency scope and findings

Only declarations assigned to a layer are checked as dependency sources. When path patterns overlap, the first declared matching layer wins.

By default, a dependency from a declared layer to an imported declaration outside all declared layers produces a finding. For example, if only Domain and Application are declared, `Application -> Shared` produces a finding even when Application has no access restriction. Add `.consideringOnlyDependenciesInLayers()` before `.asRule()` to ignore such targets. `.consideringAllDependencies()` restores the default scope. Both modes keep the restrictions between declared layers, including internal dependencies.

Layer checks follow used types, top-level functions, getters, setters, variables, and implicit extension accesses. Unused imports do not produce findings. A finding points to the import that introduced the dependency, including the owning library's import when the use occurs in a `part` file. Repeated uses from one declaration through the same import to the same destination layer produce one finding per conditional URI branch.

## Feature Slices

Slices group files by a captured path segment. With the default import, `features/(*)` maps `lib/features/login/...` to the `login` slice.

To prevent dependency cycles:

```dart
final project = const HeimdallFileImporter().importPath();

Heimdall.slices('features/(*)')
    .shouldBeFreeOfCycles()
    .check(project)
    .assertNoFindings();
```

To forbid dependencies between features while allowing them to depend on a shared slice:

```dart
final project = const HeimdallFileImporter().importPath();

Heimdall.slices('features/(*)')
    .shouldNotDependOnEachOther(sharedSlices: ['shared'])
    .check(project)
    .assertNoFindings();
```

Slice graphs include direct imports, exports, and parts. For imports through a facade, references also create edges to the slices declaring the used types or top-level values, even when the facade is outside the matching pattern. Merely exposing an unused declaration through an imported facade does not add that edge. Exported declarations are followed according to `show` and `hide` visibility.

## Built-In Checks

### Source hygiene

`Heimdall.code()` provides ready-made checks for parse errors, public-class organization, and public signatures using `dynamic`:

```dart
final project = const HeimdallFileImporter().importPath();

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

Both arguments are optional. `ignoredTypes` exempts matching signatures, including nullable and nested uses; a bare name such as `Map` exempts all its parametrizations. Import prefixes must match. Raw generic types are resolved from visible declarations and their bounds, respecting import/export prefixes, `show`/`hide`, and reexports. SDK sources are consulted lazily using the importer's `referenceOptions`; package sources require explicit permission there. Consulted sources never become validation subjects. `externalGenericTypeNames` provides a fallback for unresolved external generic types whose omitted arguments should count as `dynamic`.

### Dependency policies

These checks prevent upward relative dependencies and imports of another package's private `src/` libraries:

```dart
final project = const HeimdallFileImporter().importPath();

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

Rules fail when there are no candidates or the predicate matches no items. This catches misspelled paths and missing declarations: the Quick Start test also fails if the project has no `Repository` types.

Use `.allowEmpty()` when a rule should apply only if matching items exist. For example, DTOs must be final, but the project does not need to declare any DTOs:

```dart
final project = const HeimdallFileImporter().importPath();

Heimdall.classes()
    .that()
    .haveTypeNameEndingWith('Dto')
    .should()
    .beFinal()
    .allowEmpty()
    .check(project)
    .assertNoFindings();
```

This passes when there are no DTOs. If DTOs exist, each one must satisfy the condition; `.allowEmpty()` does not suppress their violations.

`.failOnEmpty(false)` provides the same setting on a rule or condition builder. `HeimdallConfiguration.failOnEmptySelection` controls this behavior globally.

### Reports and descriptions

A `HeimdallReport` contains `checkedCount`, `findings`, and `description`. Use `.as('description')` to name a rule or `.because('reason')` to explain its purpose. Neither `.check(project)` nor reading a report throws for violations; call `.assertNoFindings()` to enforce the result.

## Freezing Known Violations

Freezing lets you adopt a rule without immediately fixing all existing violations. The first run saves the findings as a versioned JSON baseline **and still reports them**; later runs report only new occurrences. Fixed findings in analyzed files are removed. New findings never enter an existing baseline automatically.

```dart
final project = const HeimdallFileImporter().importPath();

Heimdall.classes()
    .should()
    .beFinal()
    .freeze(storePath: '.heimdall/final_classes.json')
    .check(project)
    .assertNoFindings();
```

The default `FreezeAlgorithm.tokens` ignores line/column shifts, comments and whitespace between Dart tokens. It preserves literal contents and compares declaration headers rather than entire bodies. Identity comes from the imported snapshot's source and AST; checking a reused snapshot never rereads edited source files. The standard finding model is unchanged.

Choose the algorithm separately for each frozen rule:

| Algorithm | Compared information | Use when |
| --- | --- | --- |
| `exactLocation` | File, message, line and column | Position changes should produce new findings |
| `ignoreLocation` | File and message | A broad diagnostic-level match is sufficient |
| `sourceLine` | File, message and trimmed source line | Line movement and indentation should be tolerated |
| `tokens` | File, message and relevant Dart tokens | Formatting and unrelated declaration body edits should be tolerated |
| `structural` | File, message, enclosing symbols and relevant expression/target | Declaration or member identity should survive header and body edits |

Structural matching distinguishes owning classes, members, getters/setters and constructors. It still compares expression tokens for expression-level findings. Renaming or moving a symbol to another file normally creates a new identity. Broad modes can treat a removed occurrence and an identical replacement as the same problem. Every mode preserves **counts**: one accepted occurrence cannot hide two current occurrences.

```dart
final frozen = Heimdall.methods()
    .should()
    .haveReturnType('Result')
    .freeze(
      storePath: '.heimdall/return_types.json',
      ruleId: 'methods-return-result',
      algorithm: FreezeAlgorithm.structural,
      createIfMissing: false,
      updateMode: FreezeUpdateMode.readOnly,
      onMissingIdentity: FreezeIdentityFallback.fail,
    );
```

`createIfMissing: false` requires an existing reviewed baseline. `readOnly` never writes and always rejects a missing store; recording improvements then requires a separate writable run. The default `pruneResolved` removes resolved occurrences only when the scan root is unchanged, every originally scanned file is present, and no imported file has parse errors. This requirement applies to file-level findings too: a dependency, layer or inheritance rule can stop reporting a problem merely because another file was excluded or broken. Partial, filtered or otherwise incomplete scans preserve the entire baseline. Global ignored-violation patterns also suspend pruning while active. Use the same rule and selection when pruning; a narrowed rule is not a complete evaluation of the old baseline.

For token comparisons, `ignoreComments: false` includes comments attached to relevant tokens, and `ignoreWhitespace: false` includes inter-token whitespace. These flags do not affect `exactLocation`, `ignoreLocation` or `sourceLine`. Missing or invalid source context falls back to `exactLocation` by default; choose `FreezeIdentityFallback.fail` to require the selected strategy. A single parameter on its own line supplies syntax context even without a column. Locations inside comments or ambiguous lines with multiple parameters or declarations are not used to guess structural ownership. For precise matching, supply both line and column or an explicit custom symbol identity.

Custom identity metadata belongs to the freeze wrapper, not to diagnostic presentation. An `identityProvider` can return `FreezeIdentity(diagnosticId: ..., symbolId: ..., targetId: ...)`. A diagnostic ID replaces message text, a symbol ID supplies structural ownership, and a target ID distinguishes relevant targets. Supplying a symbol ID still preserves inferred expression targets; use a target ID to replace that inference explicitly. Supplied IDs must be nonempty. Returning null uses ordinary source inference. Diagnostic overrides require a provider supplying diagnostic IDs. For example, a custom rule that emits one stable diagnostic can select a strategy for that diagnostic:

```dart
final frozen = customRule.freeze(
  storePath: '.heimdall/custom.json',
  ruleId: 'custom-rule',
  algorithm: FreezeAlgorithm.tokens,
  algorithmsByDiagnostic: {'custom.violation': FreezeAlgorithm.structural},
  identityProvider: (finding, project) => const FreezeIdentity(
    diagnosticId: 'custom.violation',
    symbolId: 'project-policy',
  ),
  identityVersion: '1',
);
```

Custom providers must be deterministic and require an explicit `identityVersion`. Change that version whenever provider logic changes. Diagnostic overrides take precedence over the rule's algorithm. Each store records its rule ID and identity settings, rejecting mismatches without overwriting data. Checks use atomic replacement and do not rewrite unchanged baselines. Run at most one writer per store at a time.

To use another backend, supply `store: baselineStore` instead of `storePath`. Implement `FreezeBaselineStore.read()` to return serialized JSON or null, and `write(content)` to replace it completely. The same configuration validation, occurrence matching and pruning apply to every backend. Tests use an in-memory store and import committed source fixtures; they do not create source files, manifests or temporary directories. `JsonFileFreezeStore` remains the file backend and performs atomic replacement.

Commit a reviewed baseline to share it with the team. Version 1 stores finding paths relative to the imported root with `/`: importing `lib` stores `legacy.dart`, while importing the package directory stores `lib/legacy.dart`. The scan root is recorded separately relative to the package (`lib` or `.`), and participates in every identity. Moving a checkout between Windows, macOS and Linux keeps the same JSON; changing the imported root intentionally produces new findings, without modifying the original baseline. Neither finding paths nor scope metadata store absolute checkout paths. Console reports preserve absolute source locations with line and column when available, so editors can open the source directly. Paths inside message text retain their meaning relative to the imported root.

Custom finding paths may be relative to the imported root, `file:` URIs, or absolute paths within that root; project-level findings may point at the package directory. Windows imports resolve the scan directory before discovery so `lib` and `LIB` share the same source spelling. Unambiguous case aliases reuse imported source paths, while distinct case-sensitive file names remain distinct. Use one store per independently checked rule and a stable `ruleId` to detect accidental reuse. Identity keys are deterministic structured values, not process-specific `String.hashCode` values.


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
final project = const HeimdallFileImporter().importPath();
final reports = HeimdallRunner([ArchitecturePlugin()]).run(project);

for (final report in reports) {
  report.assertNoFindings();
}
```
