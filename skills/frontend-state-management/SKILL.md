---
name: frontend-state-management
description: Use when changing state owners, data flow or asynchronous UI transitions.
---

# UI state ownership

Give each concern a single owner scoped to its consumers. Keep transient edits local; share session or feature state only as far as needed. Express user actions and their outcomes explicitly. Keep data access behind the feature’s data layer.

Guard late completions after disposal, session replacement or a newer query. Preserve usable data on refresh failure. Release subscriptions with their owner. For separately loaded siblings that need invalidation after a save read `event-based-refresh.md`. For visible states read `frontend-ui-states.md`.

For Flutter implementation, read the [implementation notes](references/flutter.md).

## Verification

Exercise success, failure, retry, navigation away and reversed response order. Check for duplicate effects and stale updates.
