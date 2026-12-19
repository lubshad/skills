# Frappe list metadata

Build columns from `in_list_view`, identity/title fields, indicators, and list settings such as `add_fields`. For custom Frappe admins use **applied runtime metadata** reflecting Property Setters/Custom Fields; raw DocType flags can disagree with Desk. Keep actions/selection separate, skip hidden/internal fields unless explicitly needed, use metadata header labels, and keep horizontal overflow inside the table.

## Queries and filters

Search/filter is API-backed, never an unbounded client dataset. Top filters use `in_standard_filter`; full Desk-style filter pickers include applied readable/value metadata plus `name`, `owner`, `creation`, `modified`, `modified_by`. Picker choices are searchable local metadata, not remote requests. Global search uses `search_fields`; default sort uses `sort_field`/`sort_order`. Exposed sort choices include system `modified/name/creation/idx`, title/default-sort, and required/bold/list fields.

Query/filter/sort changes reset page one. Debounce per-character inline text `onChanged`. Exposed text operators include Equals/Like; full popovers derive operators by type and retain them in payloads. Link values use async selectors for `options` DocType, not static dropdowns. Apply Desk-compatible like/not-like wildcards; send lists for in/not-in/Between, not raw comma strings.
