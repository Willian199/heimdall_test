# Type resolution: written clauses, direct relationships and hierarchy navigation

Status: implemented. `TypeResolution` is exported by the public package barrel
and defined in `lib/src/util/enum/type_resolution.dart`. Regression coverage is
in `test/type_resolution_test.dart` and `test/type_resolution_dsl_test.dart`.
Additional scope, alias and malformed-target regressions are in
`test/type_resolution_review_test.dart`. The tests in
`test/type_resolution_consistency_test.dart` cover declaration lookup, inferred
mixin parents and cycle handling in extension inference and `await`.
Generic subject parameters, inferred mixin applications and legacy function
aliases are covered by `test/type_resolution_fixes_test.dart`, including scoped
package consultation and recursive-alias rejection.
Expression null assertions, legacy callback inference and source-side `FutureOr`
compatibility are covered by `test/type_resolution_null_assertion_test.dart`.

Review notes: the implementation keeps the mandatory initial clause separate
from parent navigation, compares explicit generic arguments by scoped identity,
and keeps general compatibility in the assignability family. Reference namespace
lookup has one implementation; rule-time resolution results are not retained.
Imported source metadata remains input data. `HeimdallProject.externalPackages`
registers permitted dependencies of the primary application by package name.
SDK libraries use their configured URI as their registry key. Each permitted
library and its parts are materialized once per project into canonical
`HeimdallFile`, `HeimdallSourceFile`, `HeimdallDeclaration` and `HeimdallMember`
models. Multiple import/export paths share those same source inputs.

The mapper preserves the names `HeimdallSourceFile` and `HeimdallDeclaration`.
Source-only collections belong to their models; lexical syntax access belongs
to `util/extension`, and rule-time resolution belongs to `util/analysis`.
The optional second argument to `HeimdallFileImporter.importPath` overrides
the importer's reference options for the entire snapshot. Passing
`const ReferenceImportOptions.none()` skips all reference discovery.
The importer reads `sdkLibrariesPath` or the selected SDK's `lib/libraries.json`
only if SDK libraries are enabled. It reads `packageConfigPath` or the nearest
`.dart_tool/package_config.json` only when packages or exact package
libraries were requested. Explicit paths replace discovery and participate
in the cache key. Whole-package permissions enumerate the Dart files
present under the configured public root. Exact library permissions select
only those entry points. The importer parses entry points and registers
their declared parts before caching the project.

`ReferenceSourceRegistry` receives a closed list of inputs for each URI.
`ReferenceSourceReader` checks both the caller's and the project's permissions.
`ReferenceSourceLoader` materializes the registered inputs without constructing
paths or discovering new sources. A standalone reader goes through
`importPath` with local source discovery disabled. The dependency rule
uses the primary package's captured `pubspecContent`.

External sources remain outside `validationFiles` and the default rule selectors.
Permissions are checked even when a library is already loaded. A and B importing
C share C's package, library files, declarations and members. Nested local sources
use the primary application's dependency graph for external consultations.
Independent projects have independent registries. Import-cache clearing does not
invalidate projects still held by callers; a new uncached import reads new inputs.

## Breaking change

**BREAKING CHANGE: `TypeResolution.direct` becomes the default for specific
relationship rules.** Existing rules that rely on inherited relationships must
explicitly opt into `TypeResolution.hierarchy` where the required initial
relationship exists, or use an assignability rule.

This affects predicate selection as well as validation. A predicate can select
fewer declarations, a positive condition can start failing, and a negative
condition can start passing after the default changes. Existing empty-selection
handling remains applicable.

Assignability remains a general compatibility rule. `areAssignableTo` and
`beAssignableTo` continue to consider all supported compatibility paths and do
not require a particular initial relationship.

## Purpose

Allow a rule to distinguish between a directly declared relationship and a target
reachable through the hierarchy of that relationship's initial type.

For example:

```dart
abstract class B {}
class C implements B {}
class A extends C {}
```

- `A` directly extends `C`.
- `A` reaches `B` by following `extends C`, then `implements B`.
- `A` does not directly declare an `implements` clause.
- `A` is assignable to `B`.

In this document, composition means a path through type relationships. Owning a
field of type `B`, accepting a `B` parameter, or forwarding calls to a `B` object
does not make the containing class a subtype of `B`.

## Configuration

```dart
enum TypeResolution {
  direct,
  hierarchy,
  textual,
}
```

Each relationship rule accepts optional `resolution` and `fromPackage` parameters.

```dart
extend('B', resolution: TypeResolution.direct);
extend('Equatable', resolution: TypeResolution.textual);
extend('Cubit', fromPackage: 'bloc');
extend('BlocBase', resolution: TypeResolution.hierarchy, fromPackage: 'bloc');
implement('B', resolution: TypeResolution.hierarchy);
applyMixin('B', resolution: TypeResolution.hierarchy);
```

Exact rules default to `direct`. Prefix, suffix and regular expression rules
default to `hierarchy`. Each rule call has its own configuration.

In either resolved mode, `fromPackage` requires the matched declaration to
belong to the named Dart package after alias expansion. Intermediate parents,
import facades and reexports can belong to other packages. Check the origin
at each candidate and continue hierarchy navigation after a package mismatch.
The filter preserves normal visibility, shadowing and consultation permissions.
SDK libraries and sources with no package name cannot satisfy a package filter.
Malformed package names and combining `fromPackage` with `textual` throw
`ArgumentError` at rule construction.

There is no `TypeResolution.assignable` enum value. Assignability is expressed
through `areAssignableTo`, `beAssignableTo`, and their corresponding variants.
They accept `fromPackage` and default to `resolution: TypeResolution.hierarchy`,
which checks compatibility regardless of the initial edge. In `direct` mode,
class and member-owner checks include the subject and its immediate parents.
Signature checks stop at the resolved signature type. In `textual` mode,
class checks use the written declaration name and parent clauses, and
signature checks require an explicit type annotation.

Every rule accepting `fromPackage` also accepts `resolution`. For name rules,
omitting the mode preserves the existing spelling and inference behavior.
Explicit `direct` resolves the type and expands aliases. Explicit `hierarchy`
also checks ancestors with their substituted type arguments.

For example, `areAssignableTo('BlocBase<int>', fromPackage: 'bloc')` checks
the package of `BlocBase`. Its argument `int` keeps its own scope. The same
filter applies to member owners, field types, return types and parameters.

## Relationship graph

A declaration has outgoing edges to the types explicitly named in its
`extends`, `implements`, and `with` clauses. An edge records its kind, resolved
type identity, type arguments, and source scope.

Subjects, initial types, intermediate types, and targets may come from different
origins: the imported project, Dart SDK libraries, or installed packages. An edge
does not stop being navigable when it crosses a library or package boundary,
provided consultation of the destination library is permitted.

Navigation follows edges from a type to its parents. It never searches for
descendants or scans unrelated declarations for matching names.

For a specific relationship rule, evaluation has two separate steps:

1. Select the subject's explicitly declared edges of the required kind.
2. Match the target directly or navigate from those initial types, according to
   `resolution`.

The first step is mandatory in all modes. Hierarchy navigation cannot invent a
missing initial relationship, borrow one from a superclass, or begin through a
different clause on the subject.

Once a valid initial edge has been selected, hierarchy mode may follow any
supported parent edge. The remaining path does not have to repeat the initial
edge kind.

For example, consider this chain where only the last two declarations come
from the permitted `bloc` package.

```text
DerivedCubit --extends--> MixedCubit --with--> CubitMixin
  --implements--> CustomCubit --extends--> Cubit<int> --extends--> BlocBase<int>
```

| Query on `DerivedCubit` | Result |
| --- | --- |
| `beAssignableTo('BlocBase')` | true |
| `extend('BlocBase', resolution: TypeResolution.hierarchy)` | true |
| `implement('BlocBase', resolution: TypeResolution.hierarchy)` | false |
| `applyMixin('BlocBase', resolution: TypeResolution.hierarchy)` | false |
| `extend('BlocBase')` | false |

For these concrete classes, assignability follows Dart's `value is BlocBase`
result. A query checks the static type obtained from source. It does not run
constructors or inspect runtime values.

## Textual mode

`textual` reads only the subject's written clause, even with
`ReferenceImportOptions.none()`. It skips declaration lookup, alias expansion,
mixin inference and parent traversal. Homonyms can therefore match.
For `extends bloc.Cubit<int>`, the queries `Cubit`, `Cubit<int>` and
`bloc.Cubit<int>` match. The queries `other.Cubit`, `Cubit<num>` and
`BlocBase` fail. Only the outer prefix and entire outer argument list may
be omitted. Explicit arguments retain their nested structure and prefixes.
Exact textual queries compare source tokens in order, ignoring whitespace
and comments. They preserve positional labels and the order of both named
record fields and named function parameters. An omitted callback return type
is distinct from an explicit `dynamic`. Patterns see the original source span,
the signature without its outer prefix, and the simple outer name.
At each position, `?` requires a written nullable suffix, `!` requires its
absence, and an unmarked name accepts either spelling.

## Direct mode

`direct` matches the target against the type on an explicitly declared initial
edge. It does not navigate that type's ancestors.

| Rule | Initial types examined |
| --- | --- |
| `extend('B')` | The type explicitly named in the subject's `extends` clause. |
| `implement('B')` | Each type explicitly named in the subject's `implements` clause. |
| `applyMixin('B')` | Each type explicitly named in the subject's `with` clause. |

If the required clause is absent, the result is false. An implicit superclass
such as `Object` does not count as a written `extends` edge.

Aliases are resolved to establish the identity of an initial type. Alias
expansion is not parent traversal: `extends BaseAlias` can directly match `Base`
when `typedef BaseAlias = Base`.

## Hierarchy mode

`hierarchy` examines the same initial types as direct mode. It first attempts a
direct match, then recursively examines their supported parent types.

Conceptually:

```text
matchesSpecific(subject, target, requiredKind, resolution):
  for each explicitly declared edge of requiredKind on subject:
    initialType = resolve edge type in its source scope
    if exactTypeMatches(initialType, target):
      return true
    if resolution is hierarchy and an ancestor of initialType matches target:
      return true
  return false
```

Each recursive step retains the current generic substitutions and source scope.
The search stops as soon as a matching path is found. Failure in one branch does
not prevent evaluation of another initial type or another parent branch.

### Extends

`extend` requires an explicit superclass on the subject. In hierarchy mode, it
may then follow that superclass's `extends`, `implements`, and `with` edges.

```dart
abstract class B {}
class C implements B {}
class A extends C {}
class OnlyImplements implements B {}
```

For `A`, `extend('B')` fails in direct mode and passes in hierarchy mode through
`A --extends--> C --implements--> B`.

For `OnlyImplements`, `extend('B', resolution: TypeResolution.hierarchy)` fails:
the subject has no explicit superclass from which to start.

### Implements

`implement` requires at least one explicitly implemented type on the subject.
Hierarchy mode starts at each explicitly implemented type and follows its
supported parent relationships, including `extends`. The implemented type may
be a class: implementing its interface does not restrict subsequent navigation
to `implements` edges.

```dart
abstract class B {}
class C extends B {}
class A implements C {}
class InheritedOnly extends A {}
```

For `A`, `implement('B')` fails in direct mode and passes in hierarchy mode through
`A --implements--> C --extends--> B`. `implement('C')` passes in either mode
because `C` is the explicitly implemented initial type.

The equivalent path `A --implements--> C --implements--> B` must also work when
`C` instead declares `implements B`. Both paths satisfy the same initial-edge
requirement; only the remaining navigation differs.

| Subject | Rule | Direct | Hierarchy |
| --- | --- | --- | --- |
| `A` | `implement('C')` | true | true |
| `A` | `implement('B')` | false | true |
| `InheritedOnly` | `implement('B')` | false | false |

For `InheritedOnly`, `implement('B')` fails in both modes: its own declaration has
no `implements` edge. `beAssignableTo('B')` passes because assignability includes
the compatibility inherited through `A`. `A` also satisfies `beAssignableTo('B')`.

An `extends` edge on the subject alone never satisfies the required initial
`implements` edge. After that initial edge, an `extends` edge on a reached type
is eligible for navigation.

### Mixin application

The Dart clause is `with`; the DSL method is `applyMixin`. This rule requires an
explicit mixin application on the subject.

```dart
abstract class B {}
mixin M implements B {}
class A with M {}
class InheritedOnly extends A {}
```

For `A`, `applyMixin('M')` passes in either mode. `applyMixin('B')` fails in direct
mode and passes in hierarchy mode through
`A --with--> M --implements--> B`.

For `InheritedOnly`, `applyMixin('M')` fails in both modes: the subject has no
written `with` clause. `beAssignableTo('M')` passes.

A mixin's `on B` constraint contributes `B` to the mixin's interface for
assignability. Specific relationship rules follow only written `extends`,
`implements` and `with` clauses. Implementing a mixin's interface does not
count as applying the mixin.

#### A mixin implementing another mixin

```dart
mixin B {}
mixin C implements B {}
mixin M implements C {}

class A with M {}
class InheritedOnly extends A {}
```

The supported path is `A --with--> M --implements--> C --implements--> B`.
The initial type does not have to implement a class; it can implement another
mixin, and navigation may continue through multiple such interfaces.

| Subject | Rule | Direct | Hierarchy |
| --- | --- | --- | --- |
| `A` | `applyMixin('M')` | true | true |
| `A` | `applyMixin('C')` | false | true |
| `A` | `applyMixin('B')` | false | true |
| `A` | `implement('B')` | false | false |
| `InheritedOnly` | `applyMixin('B')` | false | false |

Both `A` and `InheritedOnly` satisfy `beAssignableTo('B')`. For `A`, hierarchy
mode accepts the type path without claiming that `B`'s method implementations
were applied by `with`. Interface implementation and implementation reuse remain
different concepts.

#### Mixin classes used through different initial relationships

```dart
mixin class B {}
mixin class C implements B {}

class UsesC with C {}
class ExtendsC extends C {}
class ImplementsC implements C {}
```

`mixin class` can serve as either a class or a mixin. The resolver must inspect
the subject's actual clause, rather than infer an edge kind from the target's
declaration keyword. The following table uses hierarchy mode:

| Subject | `applyMixin('B')` | `extend('B')` | `implement('B')` | `beAssignableTo('B')` |
| --- | --- | --- | --- | --- |
| `UsesC` | true | false | false | true |
| `ExtendsC` | false | true | false | true |
| `ImplementsC` | false | false | true | true |

In direct mode, these specific queries for `B` all fail: each subject's written
initial type is `C`. Querying `C` instead passes only for the rule corresponding
to the subject's own clause.

#### Abstract mixin classes and generic interfaces

```dart
abstract mixin class ValueContract<T> {
  T get value;
}

mixin ValueMixin<T> implements ValueContract<T> {}

class IntValue with ValueMixin<int> {
  @override
  int get value => 1;
}

class NumValue with ValueMixin<num> {
  @override
  num get value => 1;
}

class StringValue with ValueMixin<String> {
  @override
  String get value => 'value';
}
```

`IntValue` reaches `ValueContract<int>` through
`with ValueMixin<int>` and `implements ValueContract<int>`. Therefore:

- `applyMixin('ValueMixin<int>')` passes in direct mode.
- `applyMixin('ValueContract', resolution: TypeResolution.hierarchy)` passes
  regardless of the reached generic argument.
- `applyMixin('ValueContract<int>')` requires hierarchy mode.
- `applyMixin('ValueContract<String>', resolution: TypeResolution.hierarchy)`
  fails because the substituted argument is incompatible.
- `applyMixin('ValueContract<num>', resolution: TypeResolution.hierarchy)` fails
  because the specific relationship query requires the reached instantiation.
- `beAssignableTo('ValueContract<num>')` passes under generic covariance.

The bare name and the explicitly parameterized name must follow the same
matching policy already used for exact field, return, and parameter type-name
queries. For these three subjects, the following specific queries use hierarchy
mode so that the `ValueContract` ancestor can be reached:

| Subject | `applyMixin('ValueContract')` | `applyMixin('ValueContract<num>')` | `beAssignableTo('ValueContract<num>')` |
| --- | --- | --- | --- |
| `IntValue` | true | false | true |
| `NumValue` | true | true | true |
| `StringValue` | true | false | false |

In particular, specifying `ValueContract<num>` must not accidentally accept
`ValueContract<String>` by dropping the query's generic arguments.

Abstractness does not remove a type from the graph. Abstract member requirements
must still be met for the example to be a valid concrete Dart declaration.

#### Base declarations, multiple applications, and aliases

```dart
base mixin SharedBehavior {}
base mixin class TaggedBehavior {}

final class Combined with SharedBehavior, TaggedBehavior {}
```

Both written applications are initial edges. For `Combined`,
`applyMixinAllOf(['SharedBehavior', 'TaggedBehavior'])` passes in direct mode.
Hierarchy mode searches each applied type's parents independently. Modifier
restrictions do not change which relationship the subject actually declares.

```dart
mixin RootBehavior {}
mixin ChildBehavior implements RootBehavior {}
typedef BehaviorAlias = ChildBehavior;

class UsesAlias with BehaviorAlias {}
class AppliedAlias = Object with ChildBehavior;
```

Both `UsesAlias` and `AppliedAlias` directly match
`applyMixin('ChildBehavior')` and require hierarchy mode to match
`applyMixin('RootBehavior')`. The first example resolves a type alias on the
initial edge; the second exposes the written `with` clause of a class type
alias. Neither alias changes the mandatory initial-edge rule.

#### Language validity and constraints

Use declaration forms allowed by the source library's Dart language version.
Modern plain `class` declarations are not automatically usable in `with`;
`mixin class` explicitly supports that use. Do not invent examples in which a
`mixin` or `mixin class` declares `extends` or `with`. These language restrictions
are documented in [Dart mixins](https://dart.dev/language/mixins); permitted
modifier combinations are covered by
[Dart class modifiers](https://dart.dev/language/class-modifiers).

```dart
class Base {}
mixin Restricted on Base {}
class ValidUse extends Base with Restricted {}
```

`Restricted` passes `beAssignableTo('Base')` and fails `extend('Base')`.
`ValidUse` passes `applyMixin('Restricted')`, `extend('Base')`, and
`beAssignableTo('Base')`. It fails `applyMixin('Base')` in both modes: the
`on Base` constraint on `Restricted` cannot establish that path, and the
subject's separate `extends Base` edge cannot be borrowed by a mixin query.

Apply all these variants to project-local and permitted SDK/package declarations
without special cases for declaration names, and without caching.

### Assignability

`areAssignableTo` selects declarations compatible with the target type.
`beAssignableTo` validates that compatibility. Neither requires an `extends`,
`implements`, or `with` edge as the initial step.

The subject's own type is considered first. The resolver then considers all
supported parent relationships, including mixed paths and applicable implicit
supertypes, while preserving the existing rules for nullability, generic
variance, and special Dart types.

```dart
abstract class B {}
class ExtendsB extends B {}
class ImplementsB implements B {}
mixin M implements B {}
class UsesM with M {}
class Indirect extends ImplementsB {}
```

All five runtime types `B`, `ExtendsB`, `ImplementsB`, `UsesM`, and `Indirect`
satisfy `beAssignableTo('B')`. The answer does not depend on how their path starts.

Assignability does not mean matching a collection of member names. An unrelated
class with identical methods is not nominally assignable to `B` merely because
it has the same shape.

## Behavior matrix

Given the following independent declarations:

```dart
abstract class B {}
class C implements B {}
mixin M implements B {}

class ViaSuperclass extends C {}
class ViaInterface implements C {}
class ViaMixin with M {}
```

Each cell below shows `direct / hierarchy` for specific rules. Assignability has
one result because it always considers general compatibility.

| Subject | `extend('B')` | `implement('B')` | `applyMixin('B')` | `beAssignableTo('B')` |
| --- | --- | --- | --- | --- |
| `ViaSuperclass` | false / true | false / false | false / false | true |
| `ViaInterface` | false / false | false / true | false / false | true |
| `ViaMixin` | false / false | false / false | false / true | true |
| `B` | false / false | false / false | false / false | true |

Specific rules require their initial edge even when the subject itself is the
target. Consequently, `B` being assignable to itself does not make it extend,
implement, or mix in itself.

## SDK and package types

The same resolution contract applies regardless of where a type is declared.
Targets such as `Iterable` from `dart:core` and `Bloc` from `package:bloc/bloc.dart`
must be supported, as must their compatible subtypes and intermediate ancestors.
Neither SDK nor package types require a separate resolution mode.

The resolver must use declarations from the configured SDK and the package
versions resolved for the primary application. It must not hardcode a list
of recognized framework class names or fetch definitions from a remote registry
during rule evaluation.

### SDK example: Iterable

```dart
abstract class IterableContract<T> implements Iterable<T> {}

abstract class NumberItems extends IterableContract<int> {}
```

The path is:

```text
NumberItems                         [project]
  --extends--> IterableContract<int> [project]
  --implements--> Iterable<int>      [dart:core]
```

For `NumberItems`, the expected results are:

| Rule | Result | Reason |
| --- | --- | --- |
| `extend('Iterable<int>')` | false | The written superclass is `IterableContract<int>`. |
| `extend('Iterable<int>', resolution: TypeResolution.hierarchy)` | true | The superclass's hierarchy reaches the SDK target. |
| `implement('Iterable<int>', resolution: TypeResolution.hierarchy)` | false | The subject has no initial `implements` edge. |
| `beAssignableTo('Iterable<int>')` | true | Compatibility can start through any parent relation. |
| `beAssignableTo('Iterable<num>')` | true | General assignability applies compatible generic variance. |
| `beAssignableTo('Iterable<String>')` | false | The reached element type is incompatible. |

For `IterableContract`, `implement('Iterable')` passes in direct mode because its
own declaration explicitly names the SDK type. `Iterable` is a generic SDK type;
the [Iterable API](https://api.dart.dev/dart-core/Iterable-class.html) describes
its interface and supported implementation patterns.

SDK navigation must also work when intermediate declarations are in different
SDK libraries:

```dart
import 'dart:collection';

abstract class NumberList extends ListBase<int> {}
```

This example requires following the declared SDK path from `ListBase<int>` in
`dart:collection` through `List<int>` to `Iterable<int>` in `dart:core`.
`extend('Iterable<int>', resolution: TypeResolution.hierarchy)` passes, while
`extend('Iterable<int>')` fails. `beAssignableTo('Iterable<num>')` passes.
The [ListBase API](https://api.dart.dev/dart-collection/ListBase-class.html)
documents its implemented `List<E>` interface.

### Package example: Bloc

Assume `bloc` is an installed dependency and its libraries are permitted for
consultation:

```dart
import 'package:bloc/bloc.dart';

abstract class CounterEvent {}

abstract class BaseCounterBloc<E> extends Bloc<E, int> {
  BaseCounterBloc() : super(0);
}

class CounterBloc extends BaseCounterBloc<CounterEvent> {}
```

The first part of the path is entirely determined by the subject's own source:

```text
CounterBloc                              [project]
  --extends--> BaseCounterBloc<CounterEvent> [project]
  --extends--> Bloc<CounterEvent, int>       [package:bloc]
```

For `CounterBloc`, the expected results are:

| Rule | Result |
| --- | --- |
| `extend('Bloc')` | false |
| `extend('Bloc', resolution: TypeResolution.hierarchy)` | true |
| `extend('Bloc<CounterEvent, int>', resolution: TypeResolution.hierarchy)` | true |
| `extend('Bloc<CounterEvent, String>', resolution: TypeResolution.hierarchy)` | false |
| `implement('Bloc', resolution: TypeResolution.hierarchy)` | false |
| `applyMixin('Bloc', resolution: TypeResolution.hierarchy)` | false |
| `beAssignableTo('Bloc<CounterEvent, int>')` | true |

The resolver must also follow parents declared inside the package itself. For
the hierarchy documented by the
[Bloc API](https://pub.dev/documentation/bloc/latest/bloc/Bloc-class.html), this
includes reaching `BlocBase<int>` and `BlocEventSink<CounterEvent>`.
Consequently, `CounterBloc` satisfies `beAssignableTo('BlocBase<int>')` and
`beAssignableTo('BlocEventSink<CounterEvent>')` when those targets resolve in its
scope. It still fails `implement('BlocEventSink<CounterEvent>', resolution:
TypeResolution.hierarchy)` because its own declaration has no `implements`
clause. Actual traversal must follow the installed version's declarations,
rather than assuming that every package version has an identical hierarchy.

A class directly declaring `extends Bloc<CounterEvent, int>` passes the
corresponding direct `extend` rule. The target being external does not by itself
make the relationship indirect.

### Package ancestors across project files

In [issue #13](https://github.com/Willian199/heimdall_test/issues/13), only
`counter_bloc.dart` imports `package:bloc/bloc.dart`. The subclass in
`fast_counter_bloc.dart` imports `counter_bloc.dart` and extends `CounterBloc`.
With `ReferenceImportOptions(packages: ['bloc'])`, the rule evaluates the
following chain in one traversal:

```text
FastCounterBloc -> CounterBloc -> Bloc<int, int> -> BlocBase<int>
```

Both `areAssignableTo('BlocBase')` and `beAssignableTo('BlocBase<int>')` match
`FastCounterBloc`. The same path satisfies `extend('BlocBase<int>', resolution:
TypeResolution.hierarchy)`. Direct `extend('BlocBase<int>')` fails because the
written superclass is `CounterBloc`. Without permission to read `bloc`, neither
`Bloc` nor `BlocBase` can be established from their spelling.

### Consultation, scope, and library boundaries

Use the existing reference configuration to identify which external source
libraries may be consulted. For example:

```dart
final project = HeimdallFileImporter(
  useCache: false,
  referenceOptions: ReferenceImportOptions(
    sdkLibraries: ['dart:core', 'dart:async', 'dart:collection', 'dart:typed_data'],
    packages: ['bloc'],
  ),
).importPath('lib');
```

This example uses existing importer options, rather than adding an importer mode
for hierarchy navigation. `useCache: false` disables importer snapshot reuse; it
does not by itself satisfy the separate prohibition on resolution caches.

The following requirements apply to external navigation:

- An external import makes a type available only according to its namespace and
  consultation permissions. SDK library allowlisting uses exact `dart:` URIs;
  package access may use exact `packageLibraries` entries or `packages` names.
- A permitted public facade does not automatically permit every library it
  reexports or imports. Each defining or intermediate library needed to establish
  a path must be permitted. Package-wide permission is useful when public types
  are declared in internal source libraries.
- A package's dependencies are not implicitly permitted. Paths crossing another
  package require permission for that package or the relevant libraries too.
  For example, resolving `Bloc` through a `flutter_bloc` reexport can require
  consultation of both `flutter_bloc` and `bloc` libraries.
- Resolve the requested target in the subject's scope. A visible declaration
  takes precedence. For assignability and hierarchy queries, an absent,
  unqualified public outer name can bind to a resolved ancestor during the
  normal parent walk. This applies equally to project, SDK and permitted
  package declarations. Compare the signature at each step and stop at the
  first match. Do not scan other project files or packages for the name.
- Resolve each parent in its declaring library's scope. Preserve the scopes of
  substituted arguments and resolve explicit query arguments in the subject's
  scope. Ambiguous names, local shadows and unknown prefixes cannot gain a
  match through an inherited declaration.
- Apply `show`, `hide` and prefixes where each source reference is written.
  With `import 'package:bloc/bloc.dart' hide BlocBase;`, the consumer can
  extend `Bloc<int, int>`. The package resolves its own superclass
  `BlocBase<int>`, so the consumer satisfies `beAssignableTo('BlocBase<int>')`
  even though `BlocBase` is absent from its imported names. Likewise,
  `show Cubit` preserves the supertypes of `Cubit<int>`. Consumer import
  filters must never be reapplied to an already resolved parent.
- Explicitly qualified queries still use the subject's prefix. For an import
  using `as bloc`, a query such as
  `beAssignableTo('bloc.Bloc<CounterEvent, int>')` identifies that imported type.
- Local classes named `Iterable` or `Bloc`, and homonyms from other packages,
  must not match external types solely by spelling. Use a visible import prefix
  when needed to distinguish the intended target.
- Traversed ancestors do not all need to be directly imported into the subject's
  file. They must resolve in the libraries that declare their edges and remain
  within the permitted consultation sources.
- Read the SDK selected by reference configuration and the primary application's
  package configuration, including when the local selection has nested packages.
- If a required library, definition, or SDK is unavailable or disallowed, that
  branch cannot prove the relationship. Preserve applicable importer diagnostics;
  do not fabricate a successful match or silently widen consultation permissions.
- Consulted SDK and package declarations remain reference data. They do not
  become validation subjects or increase the number of checked project classes.
- The no-caching requirement applies equally to local, SDK, and package paths,
  including paths that cross their boundaries.

## Generic target matching

Use the existing exact type-name matching policy for generic arguments, rather
than introducing different wildcard behavior for relationship navigation.
The established behavior is covered by
[`generic_type_name_rules_test.dart`](../../test/generic_type_name_rules_test.dart)
and the comparison helper in
[`string_extension.dart`](../../lib/src/util/extension/string_extension.dart).
Preserve semantic type identity and source scopes when applying that policy to
resolved relationships.

| Query | Matching policy for specific relationship rules |
| --- | --- |
| `ValueContract` | Match that declaration with any generic arguments, such as `ValueContract<num>`, `ValueContract<int>`, or `ValueContract<String>`. |
| `ValueContract<num>` | Check the outer type and the explicitly supplied argument; reject `ValueContract<String>`. |
| `ValueContract<List<num>>` | Check the supplied nested argument structure as well; reject `ValueContract<List<String>>`. |
| `Pair<num, String>` | Check every supplied argument, its position, and the argument count. |

A bare outer target means the query does not constrain its arguments. It must
not be interpreted as an explicit `<dynamic>` query or an instruction to match
only the declaration's default instantiation.

Once arguments are provided, retain and compare them after substitutions along
the selected path. For exact relationship matching, `ValueContract<int>` does
not equal `ValueContract<num>`; generic covariance remains part of explicit
assignability rules. An explicit `<dynamic>` is an argument to compare, not a
wildcard. A nested bare type inside an explicit argument list must not silently
turn into a recursive wildcard either. Keep the applicable rule family's
existing nullability policy and formatting normalization.

Generic matching and navigation are independent decisions: the query controls
which arguments to compare, while `direct` or `hierarchy` controls which types
are examined. A bare target does not bypass a missing initial relationship.
Apply this consistently to `extend`, `implement`, `applyMixin`, their predicates,
negatives, list variants, and member-owner adapters, for project, SDK, and
package types. Assignability also accepts bare targets without constraining
their arguments, and applies its existing compatibility rules when arguments
are supplied; it must still reject incompatible arguments such as `String`
where `num` is required.

## Type matching and supported declarations

- Relationship targets are exact type queries, not suffix, prefix, or regular
  expression searches. Equal simple names in different libraries do not make
  types equivalent. Import prefixes, visibility, exports, and part scopes must
  remain respected.
- Expand type aliases in their defining scopes and substitute their arguments
  before matching or following parents.
- Carry generic substitutions through every edge. If `Middle<T>` extends
  `Root<List<T>>`, then a subject extending `Middle<int>` reaches
  `Root<List<int>>`, not `Root<int>`.
- Follow the bare-name and explicit-argument policy in Generic target matching.
  For example, reaching `Root<int>` matches the bare target `Root`, but does not
  by itself satisfy `extend('Root<num>')`. General compatible generic assignment
  belongs to `beAssignableTo('Root<num>')`.
- Declaration aliases such as `class A = Base with M;` expose their written
  superclass and mixin applications as initial edges.
- Enums can expose written mixin and interface edges. Extension types expose
  their declared interface relationships; their representation is not an
  implicit edge to the representation type.
- Named extension declarations are not runtime types and must not be treated as
  assignable classes.
- An unresolved or ambiguous type cannot establish a semantic match. Continue
  through other resolvable branches, but do not fall back to a global name search.
- Invalid cyclic input must terminate. Track declarations active in the current
  recursion branch, and stop a cyclic branch without accepting it as evidence
  of a relationship. Keep generic bindings local to each branch.

## Nullability markers in DSL type queries

At each queried position, an unmarked type name accepts both nullable and
non-nullable subjects. A `?` marker requires that the corresponding subject type
admits null; a `!` marker requires that it excludes null. This policy applies
independently to generic arguments, record fields, function results and function
parameters, as well as the outer type. Markers are checked before ancestor
traversal and do not change nominal identity, bounds or variance.

For example, a field of type `Future<int>?` matches `FutureOr<int>` and
`FutureOr<int!>?`. It rejects `FutureOr<int>!` because the field is nullable, and
`FutureOr<int?>` because its Future argument is non-nullable. These are DSL
constraints, distinct from Dart assignments: Dart allows that field to be
assigned to `FutureOr<int?>`. Internal compatibility checks use source types
without query markers and retain Dart's directional nullability.

Generic function binders shadow alias parameters before component substitution,
including in bounds and nested signatures. Expanding `typedef Callback<T> =
T Function<T>(T)` with an outer argument must preserve the inner function's
independent binder.

## Null assertions in expression types

A postfix null assertion (`value!`) excludes null from the result when evaluation
completes normally. The resolver must preserve that exclusion through aliases,
generic substitutions and invocation of inferred callbacks. For a type variable,
this retains the original binder and the non-null constraint (`T & Object`).
Unknown operand types remain unknown. An assertion cannot establish their type.
Heimdall tracks this exclusion for inferred expressions even when Dart exposes
a nullable static type after instantiation of a generic field or callback.

Only the outer result changes. For example, asserting a `List<Item?>?` produces
a non-null list whose elements can still be null. The same rule applies to
records, function return types and `Future` arguments. A following dynamic member
access or invocation has its own result and may return null.

Explicitly written declaration types still take precedence: `Item? field = value!` declares a nullable field. The prefix operator `!condition` continues to
produce `bool`. Null assertions do not change dynamic downcast or generic
variance policies and introduce no retained resolution state.

For source-side `FutureOr<T>`, compatibility must hold for both `T` and
`Future<T>`, including their applicable nullability. Preserve normalized cases
such as `FutureOr<Never>` being compatible with `Future<Never>` and
`FutureOr<dynamic>` retaining dynamic compatibility. A null assertion on the union
removes null from its result, without removing nullable arguments of its Future
branch.

## DSL coverage

Both `resolution` and `fromPackage` must be forwarded consistently through:

- Predicate rules on `.that()` and condition rules on `.should()`.
- `extend`, `implement`, and `applyMixin`.
- Their negative counterparts and `AnyOf`, `AllOf`, and `NoneOf` variants.
- Reusable predicates such as `classExtends`, `classImplements`, and
  `classMixesIn`.
- Member-owner rules such as `areDeclaredInClassesThatExtend` and
  `beDeclaredInClassesThatExtend`, and the corresponding interface and mixin
  rule families.

For each list variant, evaluate each target using the selected resolution mode:
`AnyOf` requires at least one target to match, `AllOf` requires every target to
match, and `NoneOf` requires no target to match. Different targets may be reached
through different valid initial edges. Negative rules invert the positive match
using exactly the same mode; they must not perform a separate, broader search.
Existing nonempty-list validation remains unchanged.

Class, member-owner, field, return and parameter assignability queries share the same
target lookup and can begin with any subtype relationship. This includes
negative forms, list variants, reusable predicates, field-formal constructor
parameters and type parameter bounds. A written but unresolved type name can
match in `textual` mode. This mode checks syntax alone and does not establish
semantic assignability.

Relationship prefix, suffix and regular expression rules start at the subject's
own clause. They search the resolved hierarchy by default. Explicit `direct`
limits matching to the initial resolved parents, and `textual` tests only
written types. Member-owner adapters use the same class predicates.

Use `receiveParameterAssignableTo` on files, classes and executable members.
The file scope includes top-level functions and closures. Use
`haveDeclaredFieldTypeAssignableTo` for fields and `haveReturnTypeAssignableTo`
for methods and getters. All use the static signature and support
`allowDynamicDowncast: false`. Each query is bound within its declaration
and reused only for the parameters of that declaration during the operation.
An unknown target cannot be satisfied by a dynamic downcast or by `Never`.

`receiveParameterTypeName`, `haveDeclaredFieldTypeName` and `haveReturnType`
retain their name and nullability contracts. Checking the spelling of a type
reference or the receiver declared by an extension also remains a name query.

## No resolution-result caching

**Caching is prohibited in this resolution behavior.** Do not introduce or use
result caches, resolved-type lookup caches, hierarchy caches, alias-expansion
caches, memoization, node-attached cached state, or snapshot-wide reuse of
computed resolution results. Existing caches must not be used as a shortcut for
the affected resolution paths.

Each evaluation computes its answer from the imported source inputs. Parsing
and importing the source tree are separate from evaluating a rule; this change
does not require reparsing source files for every comparison.

The project-owned registry retains parsed external inputs and library handles.
It stores no name-lookup answers, expanded aliases, substituted types or hierarchy
comparison results. Package metadata and loaded file views are read-only to callers.
The same registry indexes imported file paths and original compilation-unit
identities. These associations describe source inputs; they do not resolve
directives or store their destinations. Path identity uses the path library's
platform-aware equality and hash functions.

Local generic bindings, the current recursion stack, and a collection of
declarations active in that stack are execution state, not caches. They must be
discarded when evaluation finishes and must not retain completed subproblem
results for reuse. A sibling branch must not be skipped merely because another
branch visited the same declaration under different substitutions.

For export reachability of one fixed name, a per-traversal visited set may avoid
revisiting a source through diamond routes: each edge still checks its own
combinators, and local shadowing is independent of the route. This optimization
does not apply to generic hierarchy traversal under different bindings. Implicit
extension accesses can be resolved together within a dependency operation;
neither the operation's selected extensions nor its namespaces survive the call.

Direct mode avoids transitive traversal. In hierarchy mode each incoming edge
still checks its written spelling, aliases and package origin. Once the search
forks, it expands a shared declaration once per nullability and argument
identity. Simple arguments include their source scope and lexical parameter.
Compound arguments share a vertex only when the same instance is forwarded.
The active path still stops malformed cycles that keep expanding their arguments.
The visited set belongs to one search for one target and holds no match results.

## Usage and migration

These examples illustrate the API:

```dart
// BREAKING CHANGE: the default now requires a directly declared superclass B.
Heimdall.classes().that().haveTypeName('A').should().extend('B');

// Require an initial extends edge, then allow mixed parent relationships.
Heimdall.classes().that().haveTypeName('A').should().extend(
  'B',
  resolution: TypeResolution.hierarchy,
);

// Require an initial implements edge for every selected declaration.
Heimdall.classes().that().implement(
  'B',
  resolution: TypeResolution.hierarchy,
).should().bePublic();

// Require compatibility with B regardless of the initial relationship.
Heimdall.classes().that().haveTypeName('A').should().beAssignableTo('B');

// Select every declaration compatible with B.
Heimdall.classes().that().areAssignableTo('B').should().bePublic();

// Require all listed targets from the superclass's hierarchy.
Heimdall.classes().that().haveTypeName('A').should().extendAllOf(
  ['B', 'C'],
  resolution: TypeResolution.hierarchy,
);
```

Migration requires reviewing the intended initial relationship:

| Previous expectation | Migration |
| --- | --- |
| The subject directly names the required type in the required clause. | Keep the rule; the new direct default expresses that requirement. |
| The target is an ancestor of a directly declared initial type. | Set `resolution: TypeResolution.hierarchy`. |
| The interface or mixin relationship exists only on a superclass. | Use assignability if compatibility is the requirement; hierarchy mode still requires the subject's own initial edge. |
| Any subtype of the target should satisfy the rule. | Use `beAssignableTo` or `areAssignableTo`. |

Hierarchy mode broadens traversal after the first edge. It is not an exact
restoration of every previous relationship-specific behavior, since the mandatory
initial edge and mixed-path navigation are explicit parts of the new contract.
Release notes must identify the default change as a breaking change and explain
this migration distinction.

## Acceptance criteria

Implementation must validate the following behavior with real source fixtures:

1. Omitted resolution behaves exactly like explicit `direct`.
2. Direct relationships pass; targets reachable only through ancestors fail in
   direct mode.
3. Each specific rule in hierarchy mode accepts mixed paths only after its
   required initial edge. Explicitly cover both
   `A --implements--> C --extends--> B` and
   `A --implements--> C --implements--> B`; `A` must satisfy `implement('B')`
   only in hierarchy mode in both cases.
4. An absent initial clause fails in every mode, including relationships
   inherited from a superclass.
5. Assignability accepts compatible paths starting with any supported parent
   relation and accepts the subject's own type.
6. Unrelated classes and containment do not establish compatibility. A mixin
   satisfies the interfaces of its `on` constraints.
7. Aliases, scoped identities, prefixes, generic substitution, and applicable
   nullability and variance rules remain correct.
8. Cyclic, unresolved, and ambiguous input terminates without false positives;
   a failed branch does not hide a valid alternative branch.
9. Predicates, conditions, negatives, list variants, reusable predicates, and
   member-owner adapters agree on results and forward the selected mode.
10. Evaluation performs no caching and retains no resolution state across calls.
11. Existing tests that expected inherited relationships are revised to express
    either explicit hierarchy navigation or general assignability.
12. Run the direct, hierarchy, and assignability matrix against SDK and package
    targets as well as project-local types. Include `Iterable` and `Bloc`, their
    generic instantiations, incompatible arguments, and project-defined subtypes.
13. Follow paths across project, package, and SDK boundaries, including SDK parents
    in another SDK library and ancestors declared inside an external package.
14. Test prefixed imports, public reexports, inherited types hidden from the
    consumer's namespace, local homonyms,
    partial or disabled consultation, missing dependencies, and nested local
    sources sharing the primary application's resolved package graph.
15. External consultation does not introduce validation subjects or bypass the
    no-caching requirement.
16. Mixin navigation supports classes implemented by mixins, mixins implementing
    other mixins, and multiple levels of implemented mixin interfaces.
17. Cover `mixin class`, `abstract mixin class`, `base mixin`, and
    `base mixin class` with valid consuming declarations. The subject's written
    `with`, `extends`, or `implements` clause determines the required initial
    edge regardless of whether the reached type can be used in multiple ways.
18. Validate generic substitutions through mixin interfaces, multiple `with`
    entries, aliases of applied types, and class type aliases with written mixin
    applications. An `on` constraint alone cannot satisfy a clause-specific rule.
19. Match a bare `ValueContract` against its `num`, `int`, and `String`
    instantiations. When the target is `ValueContract<num>`, validate its argument
    and reject `ValueContract<String>`. Cover nested and multiple arguments,
    negatives, list variants, and all resolution modes with eligible initial
    edges; keep exact matching distinct from generic assignability.
20. Cover offline textual matching and package restrictions across aliases,
    homonyms, reexports and mixed paths in `test/type_relationship_options_test.dart`.
