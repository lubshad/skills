---
name: backend-file-access
description: Use when accepting uploads, returning file URLs or serving protected downloads.
---

# File access

Validate uploads and associate each file with its owner and explicit privacy policy. Normalize file references at one serialization boundary. Preserve response field names. Keep private storage paths internal.

Authorize access to the owning record before issuing scoped download access or streaming content. Keep protected files private even when a browser cannot send credentials directly.

For Frappe, apply `frappe-file-images.md`.

## Verification

Test public and restricted content, missing files, unauthorized users, owner changes and expired links where applicable.
