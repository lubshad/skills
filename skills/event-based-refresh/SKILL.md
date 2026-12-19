---
name: event-based-refresh
description: Use when saved context changes must refresh independently loaded sibling, tab, modal, or feature components.
---

# Feature Refresh Events

Use a local feature event when mounted components own separate request state and context changes (role/sport/organization/profile/tenant/site/permissions) would otherwise require unrelated prop drilling. Not for cross-tab sync/server push, existing shared props/store invalidation, or natural route remounts.

**Persist, then emit.** After mutation success and local source update, publish enough new context to avoid stale listener props. Events never replace backend consistency; outbound/long backend work persists/enqueues unless sync is explicitly required.

## Contract

Use one feature-owned subscription contract with stable event names, changed IDs and cleanup. Emit from a completed action. Refresh mounted dependents once; unopened views load fresh data when opened. For Masar, React or Flutter see [event examples](references/events.md).

## Verification

Change context and confirm all mounted dependents refresh without navigation, no duplicate requests/loops, and later-opened tabs load fresh. Run platform typecheck/lint for changed files.
