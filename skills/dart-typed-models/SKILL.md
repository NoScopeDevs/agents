---
name: dart-typed-models
description: >-
  Keeps Dart and Flutter code typed with model classes instead of loose values.
  Allows a record only for a natural pair such as (lat, lng) or (x, y), makes
  every function that takes more than one value take a single model instead,
  allows raw JSON maps only in a model's fromJson and toJson, bans dynamic
  everywhere else, and turns typedefs of records into models. Has two modes:
  rules to follow while writing Dart, and an audit that finds violations in a
  file, folder, or repository, proposes a model for each, and refactors after
  review. Use it whenever writing or reviewing Dart code that returns several
  values, takes several arguments, passes JSON maps around, or uses records,
  typedefs, destructuring, or dynamic, and whenever asked to clean up records,
  parameter lists, raw types, or "primitive obsession" in Dart, even if the
  word "model" is not used.
license: MIT
compatibility: Dart or Flutter project. The audit needs rg.
---

# Dart typed models

Records, long parameter lists, and `Map<String, dynamic>` carry data without a name. A model class names it once.

Two modes:

- **Writing**: follow the rules below in every line of Dart you write or change. No report, no extra step.
- **Audit**: when asked to audit or clean up a file, folder, or repository, run "Audit". The scope is the path the user gave, and the whole repository otherwise.

## The rules

### 1. Records only for natural pairs

A record is fine only for exactly two values whose meaning is clear from position and the same everywhere: `(lat, lng)`, `(x, y)`, `(min, max)`, `(width, height)`, `(start, end)`, or with named fields, `({double lat, double lng})`. Prefer an existing type when there is one: `Offset`, `Size`, `Rect`, `DateTimeRange`, `RangeValues`, `LatLng`, or a project model.

Everything else becomes a named class: records of three or more fields, unrelated pairs like `(User, bool)` or `(List<Item>, int)`, and every record behind a typedef (rule 6).

```dart
// Bad: the caller has to guess what the bool means.
Future<(User, bool)> signIn(Credentials credentials);

// Good
Future<SignInResult> signIn(Credentials credentials);
```

For a value or a failure, use a sealed class instead of `(T?, Error?)`:

```dart
sealed class SignInResult;

final class SignInSuccess(final User user) extends SignInResult;

final class SignInFailure(final String reason) extends SignInResult;
```

### 2. Destructure models, not anonymous records

Pattern matching stays: `switch` over a sealed class, object patterns like `case User(:final name)`, and `case` guards. Destructuring an anonymous record to move values around (`final (user, isNew, token) = await signIn();`) goes. Destructuring a natural pair is fine: `final (lat, lng) = position;`.

### 3. One parameter, or one model

A function takes at most one parameter. Two or more values go in a single model. Count every parameter: positional, optional, and named, flags included. It's a fixed count, not a judgment call on whether values "belong together".

```dart
// Bad
Future<void> createUser(String firstName, String lastName, String email);
Future<List<Order>> fetchOrders(String userId, {bool force = false});

// Good
Future<User> findUser(String id);
Future<void> createUser(NewUser user);
Future<List<Order>> fetchOrders(OrderQuery query);
```

A single value stays raw: `findUser(String id)`, not `findUser(FindUserParams params)`. The rule covers public and private functions, methods, and function types: `void Function(String, int)` becomes `void Function(Purchase)`.

Exempt:

- Flutter widget constructors.
- A model's own constructor, `copyWith`, and `fromJson`.
- Overrides of an API you don't own, such as `build(BuildContext context)` or a package interface.
- Constructors that take a class's dependencies, such as a bloc taking its repositories or a repository taking its clients.
- Callbacks whose shape a framework or package sets, such as `itemBuilder: (context, index)` or a `sort` comparator.
- Generated code (`*.g.dart`, `*.freezed.dart`, `*.mocks.dart`).

### 4. `Map<String, dynamic>` only in `fromJson` and `toJson`

JSON becomes a model where it arrives. The map type appears only in a model's `fromJson` parameter, its `toJson` return type, and as a cast passed straight into `fromJson`:

```dart
final user = User.fromJson(jsonDecode(response.body) as Map<String, dynamic>);
```

Never as a variable, field, parameter, or return type elsewhere: a repository, bloc, or helper takes or returns the model. The same goes for `Map<String, Object?>` standing in for a model.

### 5. No `dynamic`

Nowhere else: not as a type, a type argument, a `var` that infers it, or `List<dynamic>`. Use the real type, a model, a sealed class, or a generic `T`. For an unknown value like a caught error, use `Object` and narrow with `is` or `switch`.

### 6. Typedefs don't get around the rules

Every typedef of a record becomes a model, natural pairs included: once a pair deserves a name, it deserves a class. A typedef of `Map<String, dynamic>` or anything holding `dynamic` goes too.

```dart
// Bad
typedef StoreDistance = (Store store, double km);
typedef Coordinates = (double, double);
typedef Json = Map<String, dynamic>;

// Good: StoreDistance and Coordinates become model classes (see "The model's shape").
```

Typedefs are fine for collections of models and for function types, as long as the aliased type follows the other rules (one parameter, no records):

```dart
typedef Stores = List<Store>;
typedef StoreFilter = bool Function(Store store);
typedef ValueBuilder<T> = T Function();
```

## The model's shape

Follow the project's model style. Without one, write:

- a primary constructor declaring the fields, `const` when it can be, with named, `required final` parameters
- `Equatable` with every field in `props`
- `copyWith` only when callers need it
- `fromJson`/`toJson` only when the model crosses a JSON boundary, with `json_serializable` when the project uses it

```dart
class const Address({
  required final String street,
  required final String city,
  required final String zip,
}) extends Equatable {
  factory fromJson(Map<String, dynamic> json) => Address(
    street: json['street'] as String,
    city: json['city'] as String,
    zip: json['zip'] as String,
  );

  Map<String, dynamic> toJson() => {'street': street, 'city': city, 'zip': zip};

  @override
  List<Object?> get props => [street, city, zip];
}
```

A check that needs a method call, like `end.isBefore(start)`, can't run in a `const` constructor. Drop `const` and put it in the constructor's in-body part, or in a factory when it must run in release builds:

```dart
class Period({required final DateTime start, required final DateTime end})
    extends Equatable {
  this : assert(!end.isBefore(start), 'end must not be before start');

  @override
  List<Object?> get props => [start, end];
}
```

Primary constructors need Dart 3.13 or later. On an older SDK constraint, write `final` fields and an in-body constructor; don't raise the constraint for this.

Before adding a model, reuse one that already holds the values. Name it after what it is in the domain (`Address`, `SignInResult`, `OrderQuery`, `NewUser`), not after the function (`CreateUserParams`); many `XParams` classes mean the names need another look. Put it next to its package's other models, and export it if a public function uses it.

## Audit

### 1. Learn the project

Read `AGENTS.md`, `CLAUDE.md`, `CONTRIBUTING.md`, and the README for the model style (`Equatable`, `json_serializable`, `freezed`, `dart_mappable`), where models live, and the format, analyze, and test commands. Use `fvm dart`/`fvm flutter` when there's a `.fvmrc`. Run the analyzer once and save its warnings as a baseline.

### 2. Find the violations

Search the scope with `rg`, excluding generated files with `-g '!*.g.dart' -g '!*.freezed.dart' -g '!*.mocks.dart'`.

```sh
# Record types in signatures, fields, type arguments, and typedefs
rg -n --type dart -P '\(\{?[^()]*,[^()]*\}?\)\??(\s*>|\s+(get\s+)?\w+\s*(=>|[(;=,)}]))|=\s*\(\{?\s*[A-Z]\w*[^()]*,[^()]*\)\s*;' [path]

# Destructuring
rg -n --type dart -P '(final|var)\s*\(|case\s*\(' [path]

# Declarations with 2 or more parameters
rg -n --type dart -U -P '\w+\s*\(\s*[{\[]?\s*(?:(?:required\s+)?[\w.]+(?:<[^()]*?>)?\??\s+\w+(?:\s*=\s*[^,()]+)?\s*,\s*[{\[]?\s*){1,}' [path]

# dynamic and JSON maps
rg -n --type dart -w dynamic [path]

# Every typedef
rg -n --type dart -U -P '^[ \t]*typedef\b[^;]*;' [path]
```

The patterns over- and under-match (the parameter search can miss function types and match one parameter with a trailing comma), so read every hit in context. Drop hits the rules allow: natural pairs without a typedef, typedefs of collections and function types that follow the rules, exempt constructors and overrides, `fromJson`/`toJson`, and the cast into `fromJson`. When a typedef becomes a model, every use of its name changes too.

### 3. Group and propose

Group violations by the model that fixes them: the same `(User, bool)` returned by three functions, or `street, city, zip` passed through five layers, is one model. For each group, propose:

- the model's name, fields, and file
- every function, call site, and test that changes
- an existing model that fits, when there is one

Then stop before changing anything. Report in your reply: the count per rule, each group with its proposal, and the dropped hits with the reason. With several packages in scope, propose one commit or pull request per package. End with a question, using the agent's question tool when it has one: which groups to apply, any name or field to change, and whether to open a pull request. Anything unanswered counts as a no.

### 4. Refactor

Apply only approved groups, one at a time, without changing behavior:

1. Add the model, with tests for equality and for `fromJson`/`toJson` when it has them.
2. Change the signatures to take or return the model.
3. Update every caller and test, including mocks and `when(...)` stubs.
4. Run the analyzer to find remaining call sites.

Note public API changes in the report; a published package needs a breaking-change note in its changelog.

### 5. Verify

Format the changed files, then run the analyzer and the tests of every changed package with coverage. Compare warnings with the step 1 baseline, keep coverage where it was (100% on VGV packages), and rerun the step 2 searches: only allowed hits should remain.

### 6. Report

List the models added, functions changed, public API changes, and hits left in scope with the reason each stayed. Commit each group as `refactor: replace <shape> with <Model>`, or one commit per package when the user approved splitting. Open a pull request only if the user said yes in step 3.
