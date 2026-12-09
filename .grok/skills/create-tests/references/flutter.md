# Flutter tests

`flutter test` unit and widget tests. This guide does not cover `integration_test`.

Harnesses, mocks, and fixtures are defined in the **current repository**. Follow those. Use the mock library neighboring tests already use (for example `mockito` or `mocktail`).

## Spec location

- Default to `test/`, mirroring `lib/`, with a `*_test.dart` filename (`lib/calculator.dart` → `test/calculator_test.dart`).
- If the repo already co-locates tests, follow that instead.
- Extend an existing file when the unit already has one.

## Test file structure

Spec files usually **nest** `group` blocks. Extend the existing hierarchy; do not assume every function gets its own root-level `group`.

Example for `calculator.dart` with `sum`, `difference`, `product`, `quotient`:

```dart
group('Calculator', () {
  group('sum', () { /* ... */ });
  group('product', () { /* new tests go here */ });
});
```

Cases are `test` for units and `testWidgets` for widgets:

```dart
testWidgets('shows the total', (tester) async {
  await tester.pumpWidget(/* app or widget under test */);
});
```

- **Library / type** — Outer `group` names the library or type under test (for example `'Calculator'`).
- **Function or unit** — One inner `group` per public function, or per **single interactive widget**. New tests for `product()` belong in `group('product', ...)`, still inside `group('Calculator', ...)`.
- **Scenarios** — Deeper nested `group` blocks group related cases (for example `when logged in`, validation errors, happy path).

The **logical scope** for new tests is the function or unit `group`, not necessarily the outermost block in the file. Match naming, nesting, and assertion style of neighboring tests in the same spec file.

## Run

Run `flutter test` on the spec path, or the project's test script when it wraps that command.
