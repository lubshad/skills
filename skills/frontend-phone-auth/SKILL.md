---
name: frontend-phone-auth
description: Use when implementing phone login, registration, verification codes or resend behavior.
---

# Phone verification

Use the provider’s number format, code length, expiry and resend policy. Read `frontend-country-code-picker.md` for region selection. Preserve entered numbers across supported login and registration transitions. Follow the approved account-discovery policy.

Prevent duplicate sends and verification attempts. Enforce limits on the server. Keep codes and credentials out of logs. Establish the session only after successful verification using `frontend-api-client.md`.

For Flutter Utils OTP, read the [implementation notes](references/flutter.md).

## Verification

Test invalid and expired codes, resend timing, failed verification, registration handoff where supported and a subsequent authenticated read.
