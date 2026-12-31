## 0.14.0

### Breaking changes

- Exact `extend`, `implement` and `applyMixin` rules now check direct relationships by default. Set `resolution: TypeResolution.hierarchy` to follow ancestors after the declaration's required initial clause. Use `areAssignableTo` or `beAssignableTo` for compatibility through any relationship.
- Exact type queries replace `strictNullability` with per-position markers, including in generic arguments. Use `?` for nullable, `!` for non-nullable or omit the marker to accept either. Prefix, suffix and regular expression rules now see the original nullable suffixes.
- Custom rules now use `HeimdallDeclaration.unit` for the parsed source, `HeimdallMember.owner` for the owning declaration and `project.resolveDirective(directive)` for directive targets. `project.validationFiles` exposes physical `HeimdallFile` snapshots.

### Changes and fixes

- Every rule that accepts `fromPackage` takes a non-nullable `resolution`. All assignability rules default to `TypeResolution.hierarchy`. Other rules default to `TypeResolution.direct` for exact names and `TypeResolution.textual` for prefixes, suffixes and regular expressions. Textual matching rejects package filters.
- Add `fromPackage` to assignability, type names, annotations, signatures, extension receivers, references, dependencies by type name, constructor calls and static calls. Package filters use the resolved declaration and respect reference permissions.
- Resolve type hierarchies across files, including ancestors hidden by import filters and mixin `on` constraints. Each project shares permitted SDK and package sources through `externalPackages`. See [#13](https://github.com/Willian199/heimdall_test/issues/13).
- Add `receiveParameterAssignableTo` for classes and files, `haveReturnTypeAssignableTo` for members, and member rules for `late` fields.
- Detect dependencies in typed `for-in` loops, type literals and explicit named constructor calls. Distinguish constructors from method calls when filtering by arguments, and distinguish reads from writes in layer dependency checks.
- Respect inverted selectors in `noFiles().that()...shouldNotExist()`.

## 0.13.0

- Fix [#31](https://github.com/Willian199/heimdall_test/issues/31): keep frozen findings stable across line shifts and documentation edits, respecting `ignoreComments`.
- **Breaking change:** Missing freeze identities now default to `ignoreLocation`. Set `onMissingIdentity: FreezeIdentityFallback.exactLocation` to retain position-based fallback. Regenerate existing baselines.
- Improve `or`/`anyOf` summaries and alternative details, preserving relative paths, owner context and regex flags.

- Add `FreezeUpdateMode.pruneMissingFiles` for [#32](https://github.com/Willian199/heimdall_test/issues/32): treat the importer as the complete scope, remove resolved entries despite missing files, and refresh the saved scope. The default pruning policy is unchanged and now warns when cleanup is blocked.
- Fix [#33](https://github.com/Willian199/heimdall_test/issues/33): include `not` in descriptions of prohibited member conditions, including calls, annotations, names, declared types, parameters and declaring classes. Rule reports and assertion headers now describe the prohibition correctly while preserving detailed findings.

## 0.12.1

- Fix export namespace propagation under strict casts by explicitly typing the empty dependent list, resolving the three analysis errors reported by pub.dev for 0.12.0.

## 0.12.0

### Changes and improvements

- Add `allowDynamicDowncast` (default `true`) to field and parameter assignability rules.
- Type-name equality accepts a bare generic name or explicit arguments. Class references, extension targets, constructor calls and class/member annotations share these comparisons without regex. Add class and file parameter type-name rules, including negative and list variants, with precise parameter locations.
- Support percent-encoded local URIs, nested package identity and language context, and directory pruning through `ExcludeDirectoriesImportOption` and test exclusions.
- Expand documentation for mapper APIs, snapshot ownership, importer filters, external-library allowlists and SDK selection.

### Fixes

- Preserve nullable index results and implicit null returns in closure inference, and infer `yield*` element types in synchronous and asynchronous generators.
- Fix type and constant annotation resolution through prefixed imports, lexical scopes and common supertypes.
- Correct dependency resolution through cyclic exports and preserve inherited generic signatures from external libraries and conditional imports, including aliases and `super` parameters.
- Fix parameter forwarding and flow promotion checks for static calls, shadowed names, binding-specific writes and guard evaluation order.
- Keep frozen or ignored empty-selection findings from reappearing during assertion.
- Resolve [#12](https://github.com/Willian199/heimdall_test/issues/12): report one finding when all `or` or `anyOf` alternatives fail, with nested diagnostics expanded by `assertNoFindings(verbose: true)`. Path alternatives retain the actual path in the summary; ignore patterns match the summary and freezing includes alternative causes.
- Resolve [#20](https://github.com/Willian199/heimdall_test/issues/20): add `mayOnlyAccessItself()`, `mayNotAccessItself()`, `mayOnlyBeAccessedByItself()` and `mayNotBeAccessedByItself()` to layer rules, preserving existing restrictions and clarifying internal access in documentation and examples.
- Resolve [#22](https://github.com/Willian199/heimdall_test/issues/22): add `definedByDependencyPaths()` to check excluded or missing local targets through imports and barrel exports, respecting `show`/`hide`. `consideringOnlyDependenciesInLayers()` ignores undeclared targets.
- Fix [#23](https://github.com/Willian199/heimdall_test/issues/23): infer omitted mixin arguments from `on` constraints and instantiated supertypes in public dynamic signature checks, including inherited signatures, while retaining findings for actual `dynamic` arguments.

### Breaking changes

- Static type inference is now enabled by default for fields, return types and parameters, including generics, inherited signatures and function calls. Unavailable or cyclic inference stays unknown.
- Type-name rules now ignore nullable suffixes at every nesting level by default (`A` matches `A?`, and `State<A?>?` matches `State<A>`). Set `strictNullability: true` to consider every nullable suffix. The literal type `Null` remains distinct, and `AssignableTo` retains Dart's directional semantics (`A` to `A?`, but not `A?` to `A`).
- `consideringAllDependencies()` now reports undeclared local dependency targets. Use `consideringOnlyImportedDependencies()` to retain the previous scope. See [#22](https://github.com/Willian199/heimdall_test/issues/22).
- Declaration rules and dependency targets now use `HeimdallDeclaration`; member rules use `HeimdallMember`. Both expose the original AST node and its owner.
- Access member metadata through `project.memberOf(node)` and directive resolution through `project.dependencyOf(directive)`. File-level resolution queries now require the project, keeping shared parsed files isolated between snapshots.
- Represent each field variable as an individual `HeimdallMember`. Use `membersOf(node)` or `memberOf(node, variable: variable)` for shared declarations and regenerate affected frozen field baselines.
- Fix [#11](https://github.com/Willian199/heimdall_test/issues/11): keep frozen findings stable across line shifts with configurable matching and portable paths. Existing baseline files must be regenerated.
- Layer definitions require matching imported files by default. Use `.layer(name).allowEmpty().definedBy(...)` for an optional layer. Registering a layer name more than once throws `ArgumentError`. `HeimdallLayers.asRule()` now returns `HeimdallRule<HeimdallProject>`, reports missing layers alongside dependency findings, and counts the project once (`checkedCount == 1`).
- Fix [#21](https://github.com/Willian199/heimdall_test/issues/21): support analyzer 13 and 14 with `>=13.0.0 <15.0.0`, dropping analyzer 12 support, and migrate formal parameter, named argument, record field, and extension type queries to the updated AST APIs.

## 0.11.1

- Add lazy SDK and package library consultation through `ReferenceImportOptions`, with explicit allowlists, configurable SDK paths, and automatic Dart/Flutter SDK detection.
- Resolve public-signature SDK generics from visible, allowlisted declarations instead of hardcoded type/library lists, respecting combinators, reexports, conditional branches and generic bounds.
- Fix [#8](https://github.com/Willian199/heimdall_test/issues/8): deduplicate layer findings per source declaration, directive, URI branch, and destination layer.
- Fix [#9](https://github.com/Willian199/heimdall_test/issues/9): report layer violations in `part` files at the owning library's import location.
- Fix [#10](https://github.com/Willian199/heimdall_test/issues/10): check top-level functions, accessors, and variables as layer dependency sources and targets, preserving import visibility and local shadowing.
- Follow referenced types, top-level values, and extension members through barrel imports when building slice dependencies, without adding edges for unused exported declarations.
- Improve layer dependency resolution for implicit extensions, inferred and promoted receivers, inherited members, operators, and generic bounds.
- Fix [#15](https://github.com/Willian199/heimdall_test/issues/15): exclude `.gen.dart` and `.mocks.dart` files by default and allow custom exclusions with `ExcludeGeneratedDartImportOption(additionalSuffixes: [...])`.

## 0.11.0

- Update the analyzer dependency to 12.0.0 and migrate library directive name handling to the current AST API.

## 0.10.3

- Preserve record type names and generic arguments across assignability checks, aliases, and inherited superclass/interface substitutions.
- Correct generic function binder comparison, nullable `Never`, extension type bounds, and SDK typed-list assignability.
- Respect extension primary constructors in inverse rules, representation/member shadowing, enum mixin getters, `this` cascades, and overriding `finally` returns.
- Recognize invoked constructor tear-offs stored in immutable locals in the same block; exclude uninvoked tear-offs and ordinary callbacks.
- Apply public-signature exemptions independently to variables sharing a declaration; exclude named-argument labels from identifier references.
- Classify relative imports by URI scheme and prevent package URI resolution from bypassing the existing traversal policy.
- Validate regression fixtures with native Dart compilation and correct invalid fixture code and the absent-class inverse-rule expectation.
- Follow imported values and functions in public signature inference, and preserve generic returns from common SDK collection, Future, and Stream APIs.
- Distinguish boolean equality/logical expressions from dynamic operator calls when inferring closure returns.
- Point import/export URI diagnostics at the matching conditional branch.

## 0.10.2

- **Breaking:** Class collections now include named mixin applications (`ClassTypeAlias`) and expose `CompilationUnitMember` elements. Use `whereType<ClassDeclaration>()` for APIs specific to class bodies.
- Traverse mixin interfaces and class aliases in inheritance rules; distinguish guaranteed list entries from conditional or loop entries.
- Respect pattern guards and value shadowing when checking field access and constructor calls, and include parameter defaults in executable checks.
- Preserve collection generic information in inferred closure signatures. Unannotated top-level functions and non-overriding methods/getters correctly expose dynamic returns.
- Preserve nested collection types through `map` and `cast`, respect explicit callback parameter types, and detect dynamic returns from function tear-offs.
- Recognize prefixed constructors even when a method has the same name, and avoid treating local function calls as constructors.
- Classify each conditional import/export branch independently, reject unsupported directive URI schemes, and report the offending upward URI.
- Fix default barrel export patterns, empty-path checks, and assertions for ignored empty-selection findings.

## 0.10.1

- Added strict field checks for list and for matching parameters forwarded to returned constructors.
- Exposed parsed compilation units from the importer and made semantic resolution metadata explicit.
- Added field modifiers, scoped expression and argument rules, and field relationships with method parameters and returned lists. Models cache syntax data internally.
- Improved dynamic detection in public signatures, type exemptions, and support for SDK and configurable external generics.
- Fixed generic method return inference, constructor call matching on value receivers, local variable shadowing in field forwarding, and SDK type name collisions with external packages.

## 0.10.0

- **Breaking:** Renamed negative and collection rules, clarified count semantics (`haveAtMost...`, `...CountOtherThan`), and removed redundant APIs.
- Unified import policies and improved conditional-URI diagnostics, parse-error combinations, and declaration checks.

## 0.9.1

- Added `preferRelativeImports()`, `preferPackageImports()`, `preferRelativeUris()` and `preferPackageUris()`.

## 0.9.0

- **Breaking change:** Frozen violation baselines now use package-relative paths with `/` separators. Recreate baselines previously stored with absolute paths; no legacy migration is performed.
- Fixed default feature dependency rules when importing `lib/` or another source subtree.
- Fixed incomplete exported type caches for circular exports while preserving `show` and `hide` combinators.
- Fixed dependency rules for declarations in `part` files by including imports from their owning library.
- Included constructor initializers when checking executable member references.
- Fixed named constructor detection for visible declarations, including prefixed imports and explicit `new` and `const` invocations.
- Fixed negated and composed project conditions throwing assertion errors when generating findings.
- Added regression coverage using static source fixtures.

## 0.8.0

- Fixed class dependency resolution for homonymous types imported through different prefixes.
- Added conditional import and export URI/target resolution across dependency, file, layer, and slice rules.
- Fixed frozen rules so new violations remain new on subsequent runs until explicitly baselined.
- Included top-level-only Dart files when building slice dependency graphs.
- Fixed null-assertion guards invalidated by assignments, calls, closures, or asynchronous suspension.
- Fixed prefixed annotations, inheritance relationships, and type aliases with homonymous imports.
- Preserved the originating URI for every resolved conditional dependency target and its diagnostics.

## 0.7.3

- Improved `publicSignaturesShouldNotUseDynamic` to report raw generic public signatures and dynamic generic arguments for types such as `Future` and `Cubit`.
- Kept collection signatures using `List`, `Set`, `Iterable`, and `Map` exempt from dynamic generic argument findings.
- Updated the built-in feature list to match the current dependency, file, class, and member rule APIs.

## 0.7.2

- Added ignore options to `publicSignaturesShouldNotUseDynamic` for selected paths and declaration names.
- Moved `pubspecShouldNotDependOn` to the dependency sight so pubspec dependency checks live under `Heimdall.dependencies()`.
- Improved feature dependency defaults to support both `lib/features/(*)` and `lib/src/features/(*)` layouts.

## 0.7.1

- Added member assignability rules for declared field types and executable parameters, including any/all/none predicate and condition variants.
- Improved type assignability resolution to respect import/export visibility and hidden aliases.
- Improved dependency sights to report file-level findings for upper-directory imports, package `src` imports, and feature dependencies.
- Improved slice capture matching so scoped patterns must match the full path before assigning a slice id.
- Improved public dynamic signature checks for type aliases, function-typed parameters, nested function signatures, and field-formal constructor parameters.
- Improved dependency detection to avoid treating type parameters as external type references.
- Updated dependency sight examples in the README to use the file-level APIs.

## 0.7.0

- **Breaking change:** Removed `conditionDescription` from `HeimdallFindings`; generic failure messages now use the owning `HeimdallCondition.description`.
- **Breaking change:** `HeimdallRule` now derives its description from `descriptionPrefix` and the condition by default; use `customDescription` for direct constructor overrides and `.as(...)` for fluent custom rule names.
- **Breaking change:** `HeimdallLayers.asRule()` no longer accepts a `description` parameter; call `.asRule().as('...')` to customize the generated rule description.
- Added negative class rule variants for multiple exact names.
- Improved `publicSignaturesShouldNotUseDynamic()` to scan all paths by default and to resolve field-formal and super-formal constructor parameters before reporting public dynamic usage.
- Reduced duplicate slice and feature-dependency findings by checking dependencies per source file instead of per declaration.
- Simplified generated rule and finding descriptions across file, class, member, layer, slice, dependency, and code-sight rules.

## 0.6.0

- Added preprocessed source, declaration, and member metadata in the importer models to reduce repeated AST traversal during rule checks.
- Improved class and member rule performance by reusing cached names, visibility, annotations, member lists, parameters, executable roots, and modifier flags.
- Optimized method, constructor, static method, annotation, and member lookup helpers to short-circuit when only a boolean match is needed.
- Simplified internal rule helpers by removing one-line wrappers and moving single-use public helpers closer to their feature implementation.
- Improved rule internals while preserving the public fluent DSL behavior.

## 0.5.3

- Added member name predicates and conditions, including starting-with, ending-with, and matching variants.
- Added member declared field type-name rules, including exact, starting-with, ending-with, and matching variants.
- Added parameter type-name matching variants and support for field-formal and super-formal constructor parameters.
- Added class member, field, method, constructor, code-unit, and parameter count rules.
- Added class reference rules for raw type and identifier references.

## 0.5.2

- Improved matching rules to report better messages and locations.

## 0.5.1

- Reviewed and improved generated rule descriptions and finding messages to avoid duplicated paths and confusing `assertNoFindings` output.

## 0.5.0

- **Breaking change:** Overhauled `.not()` and `.noneOf` handling. The internal logic was largely rewritten to fix incorrect behavior; 

## 0.4.1

- Added `no...` methods across feature rule extensions for file, class, and member predicates and conditions.

## 0.4.0

- Renamed the global empty-selection configuration from `failOnEmptyShould` to `failOnEmptySelection`.
- Empty-selection failures now distinguish between selectors that return no candidates and `.that()` predicates that match no items.
- Rules remain strict by default; tests that intentionally allow empty selections should opt in with `.allowEmpty()`.

## 0.3.1

- Added predicate builder `.not()` support for negating the next selection predicate in fluent rule chains.
- Documented the difference between builder `.not()` calls and reusable `HeimdallPredicate.not()` / `HeimdallCondition.not()` composition.

## 0.3.0

- Reworked the package around analyzer AST nodes as the primary source of rule information.
- Expanded the fluent API for files, classes, members, constructors, code units, dependencies, layers, slices, plugins, and freezing.
- Added broader built-in architecture checks for code hygiene, dependency policies, public class/file conventions, dynamic signatures, barrels, layers, and feature slices.
- Improved importer behavior, package URI resolution, parse diagnostics, path matching, and dependency graph traversal.
- Reduced source-text based checks in favor of AST-backed rule validation.
- Added more regression coverage and package self-architecture tests.
- This release contains breaking API and behavior changes from the 0.2.x line.

## 0.2.0

- Added typed all/any/none variants across file, class, and member selectors and conditions.
- Improved path matching for exact paths, path fragments, `..` patterns, and glob combinations.
- Expanded layer architecture coverage to report every problematic file.

## 0.1.0

- Added Dart source importer with package URI resolution, parse diagnostics, content hashes, and import options.
- Added fluent rules for classes, files, members, code units, dependencies, layers, and slices.
- Added built-in code, dependency, layer, slice, plugin, and freezing support.
- Added AST-aware dependency detection, including barrel exports, combinators, static calls, aliases, and local-scope handling.
- Added stricter path matching, duplicate export/import finding reduction, and public signature checks.
- Added regression fixtures and architecture tests for importer, DSL, dependency, layer, slice, and member behavior.
