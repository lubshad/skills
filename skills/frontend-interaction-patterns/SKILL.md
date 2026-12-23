---
name: frontend-interaction-patterns
description: Use when designing frontend destructive actions, confirmations, modals, Escape key dialog closing, recovery flows, action language, or refresh behavior.
---

# Frontend Interactions

## Destructive Actions

- Any destructive action that removes user data or records requires explicit confirmation before the request is sent.
- Confirmation copy should identify the affected record when that context is available.
- Do not use browser-native alerts/confirm dialogs for product UI.
- If a confirmed destructive action fails, show a product-styled error with a recovery action.
- Keep or restore the affected item after a failed destructive action so the user is not left believing the record was deleted.

## Modal And Action Consistency

- Reuse established modal/dialog/sheet patterns rather than one-off layouts.
- Modal headers, close buttons, spacing, and action areas should match the product style unless there is a clear reason to diverge.
- On mobile, complex form-oriented modals should use fullscreen task surfaces with sticky header and sticky bottom actions.

## Modal Keyboard Accessibility (Escape to Close)

- Close only the active overlay. Return the result to its owner and check that it remains active before acting. Block pointer input to embedded surfaces behind the overlay.
- Desktop `Escape` dismisses only the topmost active modal, dialog, sheet, or overlay.
- On open or content replacement, move focus inside the overlay. Prefer a named, non-editable title outside the Tab sequence. On the web, use a labelled dialog and a heading with `tabindex="-1"` and `autofocus`. Explicitly focus the heading when replacing an open sheet.
- Touch opening should not highlight Close, preselect a destructive action or summon the soft keyboard. Give a field initial focus only when immediate typing is intended. Keep visible focus on interactive controls during keyboard navigation. Limit any outline suppression to the static initial focus target.
- On dismissal, restore focus to the trigger or underlying dialog when still present.
- With unsaved form changes, `Escape` opens a discard confirmation instead. `Escape` can cancel that confirmation.

## Refresh And Invalidation

- When one saved change must refresh multiple mounted components without navigation, use `event-based-refresh.md` or the platform's feature-local state/event mechanism.

For Flutter dialogs and embedded views, read the [implementation notes](references/flutter.md).

## Verification

Open by touch and keyboard. Check the initial focus target, soft keyboard behavior, visible Tab and Shift+Tab focus, Escape and focus restoration. Check nested dismissal, unsaved edits, canceled actions, failed requests and input isolation over embedded content.
