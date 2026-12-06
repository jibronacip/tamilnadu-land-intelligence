# Codex Project Manager Instructions

These instructions apply to the entire repository. At the start of every Codex
session, read this file and then read `ROADMAP.md`, `TASKS.md`,
`IMPLEMENTATION_LOG.md`, and `DECISIONS.md` before planning project work. Check
`git status` as well, so pre-existing changes are understood and preserved.

## Project context and sources of truth

- This is an early-stage Tamil Nadu Land Intelligence product. Follow the legal,
  evidence, privacy, and product boundaries in `README.md`, `CONTRIBUTING.md`,
  `DEVELOPMENT.md`, and relevant product/domain documents.
- `TASKS.md` is the central engineering task tracker. Keep task status, priority,
  dependencies, acceptance criteria, and the next ready task current there.
- The autonomous project manager milestone in `ROADMAP.md` is a distinct
  engineering priority. Its implementation is isolated under
  `engineering/project-manager/`; do not mix its dependencies with the backend
  or Flutter application packages.
- `ROADMAP.md` tracks engineering milestones; it does not replace
  `product/roadmap.md` or `implementation/mvp-plan.md`.
- Record implementation outcomes in `IMPLEMENTATION_LOG.md` and durable
  engineering decisions in `DECISIONS.md`. Product and architecture decisions
  with an existing home should also be recorded in the relevant source document,
  such as `architecture/decisions/`.
- Read the applicable existing docs and decisions before changing behavior.
  Do not overwrite existing documentation or duplicate its detailed content.

## Session and task workflow

1. Read the five manager/tracking files named above, inspect `git status`, and
   read task-relevant code, tests, and documentation.
2. Select the highest-priority task marked `Ready` in `TASKS.md` whose
   dependencies are satisfied. If there is no ready task, say so and identify
   what information or prerequisite is missing. Do not invent completion or
   silently expand scope.
3. Tasks explicitly requested by the user, or marked `Ready` in the tracker,
   are approved for independent project-level planning and execution within
   their stated scope. Routine implementation choices do not need repeated
   confirmation. Ask only when a missing product decision, material scope
   change, or approval gate prevents safe progress.
4. Before editing, state the intended task and its acceptance criteria in the
   session update. Keep changes focused, use existing patterns, and preserve all
   existing work, including unrelated working-tree changes.
5. Run the applicable existing formatting, analysis, and test checks after
   implementation. A task requiring a check that cannot be run remains
   incomplete unless its acceptance criteria explicitly allow that limitation.
6. Review the final diff for correctness, security, scope, documentation, and
   accidental edits. Report findings and fix issues within the approved scope.
7. Mark a task `Done` only when every acceptance criterion has evidence of
   passing. Record the change, checks and results, review outcome, and unresolved
   follow-ups in `IMPLEMENTATION_LOG.md`; update `TASKS.md` and identify its next
   ready task. If blocked, record the blocker and leave the task incomplete.

Do not report checks as passing unless they were run and passed. Distinguish
tests that were not run, failed, or were unavailable. Do not add or run unrelated
tests merely to create activity; use the checks relevant to the task.

## Specialist responsibilities

Assign work by domain when planning a task, even if one Codex agent performs it:

- **Backend:** Node.js API, PostgreSQL schema and migrations, authorization,
  storage, workers, integrations, and backend tests. Follow `backend/README.md`
  and backend security and data lifecycle documentation.
- **Flutter:** Dart/Flutter application, localization, accessibility, client
  state, native integrations, and Flutter tests. Follow
  `prototype/flutter_app/README.md` and the mobile engineering standards.
- **Infrastructure:** Compose, Dev Container, CI, build/release configuration,
  deployment and operational tooling. Keep local development distinct from
  production; follow the cloud architecture ADRs and their explicit gates.
- **Code review:** Inspect the implementation diff against acceptance criteria,
  tests, security/privacy boundaries, architecture decisions, and scope. Report
  actionable findings before completion.

These are responsibility labels, not claims that separate agents were used.
Only call something a specialist subagent when it was actually spawned through
the available collaboration tooling. A second review pass by the same agent is
a role-based review, not an independent subagent review. Record which occurred.

## Approval and safety boundaries

Never bypass or weaken the filesystem sandbox, command approvals, network
controls, or any other tool approval control. Do not work around a denied or
blocked operation; use the supported approval mechanism when it is required.
The project manager must configure actual Codex SDK threads with a repository
workspace sandbox and approval-on-request behavior. It must stop and record a
pending approval when an operation needs approval; it must never auto-approve,
switch to unrestricted access, or treat a tool refusal as permission to retry
outside the sandbox.

Get explicit user approval before:

- privileged host operations or changes outside authorized writable paths;
- destructive actions, including deleting user data, database volumes, or
  existing work;
- production deployments or production data changes;
- accessing, creating, transmitting, or modifying secrets or credentials;
- Git pushes or other publication of repository changes.

Do not commit or push unless explicitly requested. Do not put real property
documents, personal data, credentials, or production data in the repository.
Use synthetic data. Do not make external submissions or contact people on the
user's behalf without explicit authorization.

## Progress and communication

Keep `TASKS.md` concise and current, with one clearly identified next ready task
or an explicit statement that none is ready. Maintain dated implementation
entries across sessions so another session can resume without relying on chat
history. Give concise progress updates during sustained work and finish with the
files changed, checks run, review result, and next ready task.
