---
name: frappe-async-external-apis
description: Use when Frappe calls external APIs, webhooks, payment/storage providers, or long-running services.
---

# Frappe External Work

Read `backend-async-work.md` for the shared contract.

Read `frappe-python.md`; external-client endpoints also need `frappe-api-contracts.md`, mounted refreshes `frappe-realtime-updates.md`.

## Execution

Use `frappe.enqueue(..., enqueue_after_commit=True)` or the dedicated job helper. Make retries idempotent; track queued/syncing/complete/failed. Log unexpected failures through `frappe.log_error()` without secrets and retain recoverable document status.

Create locally pending first where possible; save local updates before sync; prefer background external deletion. Long external processing uses polling/scheduled synchronization to terminal status. Offer manual retry when useful; UI need not wait where pending suffices.

## Verification

Check intent/status persist before job eligibility, retries avoid duplicate remote effects, failures expose diagnostic/recoverable local state, and clients receive realtime or a supported refresh at completion.
