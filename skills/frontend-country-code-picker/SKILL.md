---
name: frontend-country-code-picker
description: Use when designing or implementing country code picker visuals, search, selection, and interaction behavior.
---

# Country Code Picker Standard

## Core Rules

- The fixed-width collapsed trigger shows only flag and dial code (`+966`), not country names or ISO codes. Expanded results may include both for clarity.
- Keep flag, dial code, and phone number input aligned horizontally with consistent vertical centering.
- Use the configured backend region, then the app default. For Flutter Utils, read [region configuration](references/region.md).

## Verification

Check configured and fallback regions, selection, alignment and the submitted country prefix.
