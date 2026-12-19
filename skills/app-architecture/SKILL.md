---
name: app-architecture
description: Use when creating features, choosing module boundaries or restructuring an application.
---

# Application architecture

Follow a comparable feature from entry point to storage. Keep feature-specific views, behavior, models and data access together. Give each dependency one owner. Move code into shared modules when multiple features need the same contract.

Keep entry points thin. Route and transport layers translate external input; feature logic owns decisions. Keep environment settings and credentials out of views. For new applications read `project-scaffolding.md`. For shared UI use `frontend-components.md`; for state ownership use `frontend-state-management.md`.

For Flutter implementation, read the [implementation notes](references/flutter.md).

For MasarNext modules and server routes, read the [implementation notes](references/nextjs.md).

## Verification

Trace one feature end to end. Check dependency direction, public imports and environment separation. Run the affected module checks.
