---
name: plan-implementation
description: >-
  Write PLAN.md at the repository root for a task or a bug. The plan breaks
  that issue into implementation steps. Use when the user gives an issue
  number and asks for that plan, or invokes this skill with no other text
  on a branch named `<number>-<description>`. A feature is refused until it
  is broken into tasks. Does not implement steps or mark them complete.
  implement-next-step does that.
---

# Plan implementation

**Scope:** Write **`PLAN.md` at the repository root** only. Do not implement a step, edit application or test code, commit, or set Status to complete.

This skill writes the only `PLAN.md` for a change, at the repository root. Each step lists the test files for the change it makes. There is no `PLAN.md` beside a spec.

Not **create-tasks** (GitHub child tasks under a feature).

## Issue number

The current repository owns the issue. Use the first match.

1. The user gives an issue number. Use that number.
2. The request is only this skill, with no issue number and no other text, and the current branch matches `^[1-9][0-9]*-.+` (a positive integer, a hyphen, then a description). That integer is the candidate. Use it when the issue loads. When it does not, follow match 3.
3. Otherwise, ask for the issue number and wait. Do not write `PLAN.md`.

For match 1, or a match 2 candidate, load `gh issue view <number> --json title,body,state,url,comments,issueType`. If the user gave a number and `gh` cannot load it, stop and say so.

A bare `/plan-implementation` on `73-reset-the-warp-core` is match 2 for issue #73.

## Prerequisite

The work must be on a feature branch, not `main`. Read the current branch with `git branch --show-current`.

Accepted branch names, compared to the issue number and title. Slug the title in lowercase with spaces turned into hyphens. Issue #73, "Reset the warp core", accepts:

- `feature/reset-the-warp-core`
- `feature/` plus other wording close to that title
- `73-reset-the-warp-core`

If the branch is `main`, stop. Do not write `PLAN.md` and do not ask to continue on `main`.

If the branch matches none of those, ask whether this branch is the correct feature branch and wait. Do not write `PLAN.md` until the user confirms.

## Chunks

- The size of the chunks for the task is determined by a logical breakdown of the bug or task
- The chunk should be large enough to be a meaningful and self-contained change, but small enough for a human to quickly review, both within the PLAN.md and in the code
- The chunks will be labeled as [STEP-###]
- The working flow after the plan is generated is that a user will ask for a step to be implemented. After the step is implemented (AI), the human will review the change, potentially request changes or make the changes themselves, and eventually commit the change
- As such, each step must pass the repository's commit gate (lint, test, and build when present) without warning or error at the end of the step
- Do not generate any steps that do not make modifications (that is, no step that simply runs the regression tests, as that is done as part of the completion criteria of every step)
- The human will ask for steps to be marked complete as they are implemented, so the "Status" in the step table is important

Leave every Status value empty. **implement-next-step** sets Status to `complete` in the table and under that step after the user validates it. This skill does not.

Number steps `[STEP-001]`, `[STEP-002]`, in dependency order. A later step may assume earlier steps are already committed. Each step, on its own, must leave the commit gate clean.

## Commit gate commands

Resolve the project's `lint`, `test`, and `build` commands from local agent config (`AGENTS.md`, `CLAUDE.md`, `.cursor/rules/`) or the repository's tooling (`package.json`, `Makefile`, etc.). When matching common project commands, use this priority order for each role (picking the first command that exists in the project):

- **lint:** `pnpm lint` (or `npm run lint`), `make lint`, `make check`
- **test:** `pnpm test` (or `npm test`), `make test`
- **build:** `pnpm build` (or `npm run build`), `make build`, `make web`, `make`

If `make check` is used for `lint` and the `check` target in `Makefile` already includes the `test` target, skip the separate `test` command in the gate.

A project may not yet have a `build` command. If `build` is absent, move forward with `lint` and `test` (or `make check` alone when it already runs `test`) as the gate.

If `lint` or `test` cannot be found, stop and ask. When the project uses non-standard commands, ask the human for the commands and instruct them how to add a commit-gate section to their local agent config (for example, adding the `lint`, `test`, and optional `build` commands to `AGENTS.md`, `CLAUDE.md`, or a rule file under `.cursor/rules/`) so future runs pick them up automatically.

## Stop and ask

Do not write `PLAN.md` until these are settled. Ask in chat, list every open choice together, and wait. Do not record an unanswered choice as a Decision.

- The issue number is not resolved (**Issue number**, match 3).
- The current branch matches none of the accepted names in Prerequisite, and the user has not confirmed it.
- A step depends on a choice the issue does not settle (behavior, API, or which part of the code owns the change).
- `PLAN.md` already exists.
- The repository's `lint` or `test` command cannot be identified (a missing `build` is OK). Do not invent a package manager, target, or linter. Ask the user for the missing commands and show them how to record the commands in local agent config (`AGENTS.md`, `CLAUDE.md`, or `.cursor/rules/`).

After the user answers, those choices are settled. Then write the plan.

## Workflow

1. Read the current branch. If it is `main`, stop.
2. Resolve the issue per **Issue number**.
3. If the branch is not `feature/` plus the title slug or wording close to the title, and not `<issue-number>-<title-slug>`, ask whether it is the correct feature branch and wait.
4. Classify `issueType.name`.
   - `Feature`: stop. Tell the human to break it into tasks first. Do not write `PLAN.md`.
   - `Task` or `Bug`: continue. A task is one unit of work, stand-alone or a child of a feature, and is never a parent. Write root `PLAN.md` in this request. Do not stop to propose splitting the issue into child issues. Do not refuse it for being large. Do not read sub-issues.
   - `issueType` null, or any other name: name what was found and wait. Do not write `PLAN.md`.
5. Read the code the issue touches. Name real files only. State current behavior from that code.
6. The step lists the test files for the change it makes and states what they assert. Do not require a failing test before production code. Do not add a new test suite when that area has none and the issue does not ask for tests. Do not write a second `PLAN.md`.
7. Resolve the commit gate (`lint`, `test`, and `build` when available) per **Commit gate commands**. Those commands must succeed with no warning or error.
8. Write root `PLAN.md` with the sections below.
9. Tell the user to review and edit the plan. **implement-next-step** implements the next incomplete step and marks it complete only after the user validates it.

## PLAN.md sections

Title: `# PLAN-<number> — <short title>`

First lines: `Issue: [#<number>](<url>) (<state>).` Then dependency, related issue, or parent feature links only when the issue states them.

One short paragraph of current behavior, with the files and symbols the steps change.

**Decisions** — one settled choice per bullet. Omit the section when the issue already settled every choice the steps need.

**Out of scope** — exclusions stated by the issue, and neighboring work a step must not absorb. Omit the section when there is nothing to exclude.

If acceptance depends on specific observable values or wording, add a short contract section that lists them. Otherwise omit it.

**File order** — this table. Leave Status empty. Each step changes at least one file. List files in edit order.

| Order | Step       | Status | Files                   |
| ----- | ---------- | ------ | ----------------------- |
| 1     | [STEP-001] |        | `path/a`, then `path/b` |

**Commit gate** — the human commits. A spot-check does not replace the gate. Record the repository's commands (omit `<build>` when the project does not have a build command, and omit `<test>` when `make check` already runs the `test` target):

```bash
<build>
<test>
<lint>
```

State that every commit-gate command must succeed with no warning or error before that commit.

**Each step** uses this shape. The same `[STEP-###]` label appears in the table and the heading.

```markdown
## [STEP-001] <imperative title>

**Status:**

**Acceptance criteria:** <observable outcome of this step>

**Files**

1. `path` — <what changes in this file>

**Change**

<Concrete change. Enough to implement without re-deriving the issue.>

**Spot-check**

<narrowest existing test command for this step's files>

- <what that run should show>

**Done when:** <acceptance criteria hold, and the commit-gate commands succeed with no warning or error.>

**Commit:** the commit-gate commands succeed with no warning or error.
```

Omit **Spot-check** when the repository has no narrower test command for that step.
