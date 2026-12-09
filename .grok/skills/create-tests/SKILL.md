---
name: create-tests
description: >-
  Add unit tests for behavior that already exists in the codebase. Supports
  Vitest, Flutter tests, and other TDD-style unit frameworks such as Jasmine.
  Use when the user asks to test existing functionality, add coverage, or write
  tests for a component, page, service, or widget. Tests for behavior that is
  not in the tree yet belong on the root implementation PLAN.md.
  plan-implementation writes that plan when it does not exist.
  implement-next-step carries out the step once the plan exists.
---

# Create Tests for Existing Functionality

**Scope:** Implement tests only. Do not add or change product features unless the user explicitly asks.

Tests for existing behavior **should pass** when written correctly. If they fail, investigate: wrong assumptions, flaky setup, or a bug in production code — explain what you find.

When the user names a GitHub issue for **context only**, use `gh issue view` to understand acceptance criteria, and treat all tests as **existing functionality**. When the user wants tests for behavior that is not in the tree yet, stop. If the root implementation `PLAN.md` does not exist, point them at **plan-implementation**. If it exists, point them at **implement-next-step**. Do not write those tests in this skill.

## Choose one runner

Detect the runner before writing tests. Then read exactly one of these files and follow it. Do not read the other two.

- Vitest → [references/vitest.md](references/vitest.md)
- Flutter → [references/flutter.md](references/flutter.md)
- Jasmine, Jest, Mocha, and similar unit runners → [references/tdd-unit.md](references/tdd-unit.md)

1. If the user names one of those runners, use that file.
2. Otherwise decide from the unit and the tests already next to it:
   - `*_test.dart` or `flutter_test` → Flutter
   - A Vitest import, `vitest.config.*`, or a Vitest test script → Vitest
   - Jasmine, Jest, Mocha, Karma, or their globals → Jasmine, Jest, Mocha, and similar
3. If that unit has no spec yet, use the nearest package manifest (`pubspec.yaml`, `package.json`) for the same signals.
4. If the repo has more than one runner, choose the runner that already owns that package or directory. Do not pick from the repo root when another package is the one under test.
5. If nothing matches, or the only runners are end-to-end (Playwright, Cypress, `integration_test`), stop and ask. Do not invent a runner and do not read a flavor file.

## Workflow

1. **Identify the unit** — Source file(s), export, component, or widget, and behaviors to cover (user scope or inferred from code).
2. **Study neighboring tests** — Mocks, mount or render, and async patterns already used for similar units.
3. **Read implementation** — Handlers, props, branches, data flow; cover meaningful paths, not exhaustive noise.
4. **Implement tests** — Follow the flavor guide for spec location and structure. Follow project rules, and use shared test data helpers when present.
5. **Run tests** — Use the command from the flavor guide. Fix test code if setup is wrong; report likely product bugs if behavior contradicts the implementation the user intended to test.
