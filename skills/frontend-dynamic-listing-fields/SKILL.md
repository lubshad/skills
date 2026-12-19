---
name: frontend-dynamic-listing-fields
description: Use when metadata controls listing columns, filters, search fields or sorting.
---

# Dynamic Listing Fields

Owns schema-selected columns/search/filter/sort, not architecture, navigation, actions, pagination widgets, header, refresh, or general API contracts. Read `frontend-admin-panels.md` → `frontend-listing-screens.md` → `frontend-ui-states.md` → this skill.

## Applied metadata, not raw schema

Use effective runtime metadata, including customizations and list settings. Use permitted identity, title, indicator and visible fields. Keep actions separate and horizontal overflow within the table.

## Queries and filters

Derive searchable fields, filter choices, operators and sort defaults from the effective schema. Search local field definitions locally; query records and linked values through the API. Preserve operator types, ranges and arrays in requests. Reset pagination on query changes.

For Frappe, apply the [list metadata mapping](references/frappe.md).

## Cell-to-filter

Only nonempty **secondary rendered value items** toggle `=` using raw values; repeating the same field/value removes that filter. First/subject column remains identity/detail navigation. Surrounding cell whitespace keeps normal row/detail behavior; never steal checkbox/actions/View/Edit/Delete. Empty/fallback `Not set` and Attach/Image/Table/Button/HTML layout fields are not filter targets.

## Rendering

- Data/Link/Select: text cells; appropriate text/searchable-link filters.
- Small Text/Text/Text Editor: truncated text; filter only if product/metadata supports it.
- Date/Datetime: formatted values; supported date/range filters.
- Int/Float/Currency/Percent: right-aligned; supported numeric filters.
- Check: compact boolean cell/filter.
- Attach/Attach Image/Table: excluded by default unless explicitly needed.

Missing values use clear `Not set`-style fallback.

## Verification

Compare columns to applied metadata **plus settings**, including runtime customizations, before calling mismatches UI bugs. Check metadata filters/search, backend operators/sort/page resets, and existing pagination/refresh/add/navigation/delete/selection/state behavior. Run platform formatter/analyzer/linter.
