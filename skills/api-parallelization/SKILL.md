---
name: api-parallelization
description: Use when adding, reviewing, or optimizing multiple independent API calls or remote loads.
---

# Parallel API Loads

**Dependency before concurrency.** Classify consecutive awaits:

- Dependent: later work needs a result, refreshed auth, persisted state, or completed side effect; keep ordered.
- Independent: known inputs and no shared mutation; start/await together.
- Enrichment: load base records, then group/batch follow-ups rather than per-item requests.

Keep ordered writes, workflow/payment/destructive operations, and rate-limited calls sequential unless the contract permits concurrency. Prefer a supported bulk operation for batch writes.

For Dart, TypeScript or Frappe, follow the matching [execution notes](references/execution.md).

Required-data failures fail the combined operation through normal handlers. Isolate optional enrichment failures without discarding base data; never hide required failures for parallelism.

## Verification

Check real dependencies for serial awaits, batched enrichment, ordered side-effect safety, and accurate loading/refresh/retry states.
