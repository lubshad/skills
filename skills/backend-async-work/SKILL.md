---
name: backend-async-work
description: Use when calling external services from a backend or processing long-running requests.
---

# Background work

Persist local intent and pending status first. Run external calls and long work in a background job unless synchronous behavior is explicitly required. Record the reason when a verified result must precede success.

Make jobs eligible only after commit. Handle enqueue failure and duplicate delivery. Use idempotent operations, bounded retries and recoverable failure status. Keep secrets out of diagnostics. Give consumers a way to observe completion.

For Frappe, apply `frappe-async-external-apis.md`.

## Verification

Check rollback, enqueue failure, worker failure, duplicate delivery and retry. Verify the request returns promptly and status reaches the client.
