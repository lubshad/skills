---
name: frontend-dynamic-tabs-fields
description: Use when metadata controls detail tabs, fields, visibility or validation.
---

# Dynamic Detail Fields

Owns schema-driven rendering/visibility/required state, not save flow, architecture, page chrome/overview, uploads, or general API contracts. Read `frontend-admin-panels.md` → `frontend-forms.md` → `frontend-ui-states.md` → `frontend-admin-detail-pages.md` → this skill.

## Load once, in parallel

Start metadata at parent detail opening alongside record fetch, not after loaded-record form mounting. Reuse that request for the form; parent replaces it on retry. Record values and layout/control/dependency schema remain separate.

## Layout

Map schema groups to tabs and sections. Treat columns as layout. Omit hidden or internal fields and empty groups. Preserve drafts across tabs and honor explicit product layouts.

## Controls and dependencies

Match control and keyboard to the field type. Use searchable selectors for remote relationships. Show child records as summaries unless editing is requested. Enable upload actions only within scope.

Recompute visibility and required rules on draft changes. Skip hidden controls in client validation. Use the supported schema evaluator and documented fallback for unknown conditions. Server authorization and validation still apply.

For Frappe, apply the [field and expression mapping](references/frappe.md).

## Verification

Compare layout/control mappings to metadata; check hidden/empty suppression, draft retention, reactive visibility/required expressions and fallback behavior. Run platform formatter/analyzer/linter.
