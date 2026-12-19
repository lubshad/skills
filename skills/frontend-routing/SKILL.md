---
name: frontend-routing
description: Use when changing routes, deep links, navigation arguments, guards or redirects.
---

# Navigation and deep links

Pass stable IDs and minimal typed arguments. Support direct entry without a previous screen. Resolve current data and access at the destination; enforce permissions on the server.

Limit startup redirects to startup. Only the active route may navigate on asynchronous completion. Preserve input on failed authentication. Follow established back and replacement semantics.

For Flutter implementation, read the [implementation notes](references/flutter.md).

## Verification

Open a deep link directly and through navigation. Check back, reload where supported, denied access and late responses from a previous screen.
