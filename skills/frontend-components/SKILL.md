---
name: frontend-components
description: Use when creating reusable UI or changing component boundaries.
---

# Shared components

Check existing controls first. Keep feature-only UI with its feature. Shared controls accept values, accessible labels and callbacks. Keep feature state, permissions, navigation decisions and data fetching with the caller.

Use the existing image loader and fallback. Keep protected file access behind the authenticated opener. For loading and failure presentation read `frontend-ui-states.md`.

For Flutter implementation, read the [implementation notes](references/flutter.md).

## Verification

Check callers with different data, long labels, missing assets and disabled actions. Confirm shared modules have no feature dependencies.
