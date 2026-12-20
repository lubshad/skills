---
name: frontend-ui-states
description: Use when adding progress indicators or designing loading, empty, no-results, error/retry, or incremental data states.
---

# UI States

Remote-data surfaces handle initial loading, true empty, search/filter no-results, retryable error, and applicable loading-more. Fully local synchronous presentation needs no loading/retry; small mutations use inline pending/error, not full-page states.

## Keep useful content visible

Reuse shared components and consistent layout-matching skeletons for initial lists/tables. Refresh/later-page requests and failures retain loaded records instead of full-screen spinners.

Stack temporary progress bars and spinners over the affected region or its existing spacing. Keep them out of layout flow, including any padding or gaps. Preserve the size of controls, keep labels readable, and let input pass through passive overlays. Give each indicator an accessible label.

Empty titles are brief/factual; descriptions explain expected content/recovery. True empty offers Add when permitted; no-results suggests adjusted/cleared filters. Errors are human-readable, secret-safe, product-styled, with retry when supported—not raw exceptions or browser alerts.

Listings use `frontend-listing-screens.md`; forms/mutations `frontend-forms.md`.

For Next.js projects with the shared EmptyState component, read the [implementation notes](references/nextjs.md).

## Verification

Compare the same content before, during and after loading. Check that nearby controls and following content stay in place, scroll position stays stable and the overlay clears on success or failure.

Reach each applicable state, retain data through refresh/retry failure, and ensure retry repeats the failed operation with current query/form state. No raw server/exception exposure.
