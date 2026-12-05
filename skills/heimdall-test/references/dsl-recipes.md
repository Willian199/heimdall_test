# Shared DSL semantics

## Method catalog

- `that`
- `should`
- `and`
- `or`
- `not` (predicate/condition builder)
- `andShould`
- `orShould`
- `satisfy`
- `allowEmpty`
- `failOnEmpty`
- `check`
- `assertNoFindings`
- `because`
- `as`
- `freeze`

## Usage

All snippets use `package:heimdall_test/heimdall_test.dart` and an imported `project`. Paths below assume `importPath()`.

`importPath()` defaults to `lib/`, so use `src/domain/**` for `lib/src/domain/` and `**` for all imported files. Repeating `lib/` in a DSL path pattern prevents it from matching the default imported paths. The examples use import-relative paths throughout.

## Selection and composition

```dart
Heimdall.files()
    .that()
    .resideInPath('src/domain/**')
    .should()
    .not()
    .importUri('dart:io')
    .and()
    .haveNoParseErrors()
    .check(project)
    .assertNoFindings();
```

Predicate builders compose with `.and()`, `.or()`, and `.not()`. After a condition returns a rule, continue with `.and()` or `.or()`. Condition builders also expose `.andShould()` and `.orShould()`. Builder `.not()` applies to the next DSL call. For explicitly grouped reusable logic, use `HeimdallPredicate.allOf/anyOf/noneOf` or `HeimdallCondition.allOf/anyOf/noneOf` with nonempty inputs.

The `noFiles()`, `noClasses()`, and other `no...` entry points invert the final condition per selected item. For example, `Heimdall.noFiles().should().importUri('dart:mirrors')` forbids that import. Avoid combining inversion and already negative methods unless the resulting logic is intended.

## Paths and incremental adoption

Use `/` in patterns. `*` stays inside one path segment; `**` crosses segments; `..service..` matches a segment named `service`. After normalization, simple patterns without `/`, `.` or `*` use `contains` on the list of path segments: `data` behaves like `..data..`, selecting `features/data/user.dart` but excluding `database/user.dart` and `metadata.dart`. Plain patterns containing `/` or `.` require equality with the full relative path: `data/repository` excludes descendants and `user.dart` excludes `domain/user.dart`. Use `data/**` for descendants of the root's `data/`, `**/data/repository/**` for that directory sequence's descendants at any depth, and `**/user.dart` for that complete file name. Wildcards and `..` patterns take precedence over plain matching. `pathMatches(...)` can verify a pattern against an actual `relativePath`.

To adopt a rule gradually while keeping a baseline of existing violations:

```dart
Heimdall.classes()
    .should()
    .beFinal()
    .freeze(storePath: '.heimdall/final_classes.json')
    .check(project)
    .assertNoFindings();
```

The first run records existing findings. Later runs fail on new findings and remove resolved entries. Keep the baseline under version control when sharing it with the team; do not regenerate it merely to make a test pass.
