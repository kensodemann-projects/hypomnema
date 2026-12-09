# TDD-style unit tests

Jasmine, Jest, Mocha, Karma, and similar `describe` / `it` unit runners. Follow the runner the spec and package already use. Do not introduce Vitest or Flutter APIs.

Use that runner's existing imports and globals. Match neighboring setup (for example Angular `TestBed`) instead of prescribing one.

## Spec location

Use the repo's spec filename and folder (`*.spec.ts`, `*.test.js`, or whatever neighboring tests use). Extend an existing file when the unit already has one.

## Test file structure

Spec files usually **nest** `describe` blocks. Extend the existing hierarchy; do not assume every function gets its own root-level `describe`.

Example for `calculate.ts` with `sum`, `difference`, `product`, `quotient`:

```typescript
describe('calculate', () => {
  describe('sum', () => { /* ... */ });
  describe('product', () => { /* new tests go here */ });
});
```

- **Module / file** — Outer `describe` names the file or module under test (for example `'calculate'`).
- **Function or unit** — One inner `describe` per **exported function** in a service/module, or per **single interactive unit** on a component. New tests for `product()` belong in `describe('product', ...)`, still inside `describe('calculate', ...)`.
- **Scenarios** — Deeper nested `describe` blocks group related cases (for example `when logged in`, validation errors, happy path).

The **logical scope** for new tests is the function or unit `describe`, not necessarily the outermost block in the file. Match naming, nesting, and assertion style of neighboring tests in the same spec file.

## Run

Run that package's unit-test script (for example `ng test`, `jest`, or `npm test`).
