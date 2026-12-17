---
name: collect
description: Use when you want to collect points across messages and implement them together after planning.
disable-model-invocation: true
---

# Collect

Start only on explicit `@collect` invocation. Keep the batch in this conversation.
Capture points sent with the invocation. If empty, reply “Ready to collect. Send
your points, then say `done`.” Repeated invocation resumes an open batch.

## Collect across turns

- Treat each subsequent user message as material for the batch, even when
  phrased as an implementation request. Defer investigation, questions, and
  changes until collection ends. A mode switch alone keeps the batch open.
- Give each distinct point a stable number. Keep exact constraints, examples,
  and attachment references with the relevant point. Omit secret values.
- Apply clear corrections and removals in place. Keep other numbers unchanged.
  Flag ambiguous edits or conflicting requirements for review at `done`.
- Acknowledge only the changes, one short line each: “Added #1 — Search by name.”
  “Updated #1 — Include phone numbers.” “Removed #2.”
- After compaction, recover missing points and edits from this session's history
  before continuing. If recovery is incomplete, identify the gap before planning.

## Controls

Recognize standalone commands or clear instructions about the batch. Treat
quoted words and UI labels such as “Cancel” as content.

- `list`: Show active points and unresolved issues. Keep collecting.
- `cancel`: Close the batch and discard it from the work scope.
- `done`: Stop collecting. If empty, say so and close. Otherwise follow the
  relevant workspace skills and inspect the affected areas read-only. Group
  any questions that still require user decisions into one round. Present one
  plan covering every active number, dependencies, and checks. Incorporate
  answers and corrections before implementation.
- `implement`: Treat an explicit request to implement the batch as `done` if
  still collecting. In Plan, present the plan and explain that execution needs
  Build. In Build, carry out the agreed points together once blockers are
  resolved. Preserve required approvals. Close the batch after reporting.

## Verification

Match the plan to every active number, excluding removed points. After execution,
report each number's outcome, checks run, and any blocked or unverified work.
