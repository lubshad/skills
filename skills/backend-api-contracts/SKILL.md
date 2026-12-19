---
name: backend-api-contracts
description: Use when changing endpoints, serializers or response formats consumed by clients.
---

# API contracts

Check current callers before changing a contract. Prefer additive changes. Keep field names, types and error shapes consistent across list, detail and write responses. Use shared serializers for common fields.

Persist stable IDs; supply permitted display labels separately. Keep IDs usable when labels are missing, duplicated or restricted. Validate inputs, ownership and action permissions before side effects. Bound collection sizes. For attachments read `backend-file-access.md`.

For Frappe, apply `frappe-api-contracts.md`.

## Verification

Compare success and error payloads to callers. Test invalid inputs, unauthorized and cross-owner access, round trips and compatibility with existing consumers.
