---
name: backend-realtime
description: Use when publishing committed changes or refreshing clients from server events.
---

# Server updates

Publish after commit. Scope delivery to authorized subscribers and affected records. Prefer standard invalidation events and refetch authoritative data. Respect transaction boundaries for batch work.

Share connections within a session. Release subscriptions on exit or identity change. Bound recovery, coalesce duplicates, and refresh affected rows against current filters. Protect unsaved drafts and avoid a second visible reload after a local save. For in-process sibling updates use `event-based-refresh.md`.

For Frappe, apply `frappe-realtime-updates.md`.

## Verification

Test rollback, cross-session changes, filtered membership, unsaved drafts, reconnect, logout and listener counts after repeated navigation.
