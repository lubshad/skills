---
name: frontend-page-performance
description: Use when changing initial data loading, server rendering or slow page transitions.
---

# Initial rendering

Identify what the first usable screen needs, including access checks. Await only those dependencies before rendering. Defer later steps, unopened dialogs and optional lookups until needed. Start independent work together per `api-parallelization.md`.

Keep the rest of the page usable while a control loads its options. Give that control a local failure and retry path. Bound the first page of collections.

For Next.js page edits, read the [implementation notes](references/nextjs.md).

## Verification

Throttle optional requests. Verify the initial task becomes usable before they finish, access checks still run, and navigation does not duplicate requests.
