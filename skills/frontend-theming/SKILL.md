---
name: frontend-theming
description: Use when changing colors, typography, fonts, motion or notification styling.
---

# Theme and feedback

Use existing semantic tokens and shared styles. Keep fonts local where the project supports bundling. Define input, disabled, focus and error treatments centrally. Respect user text scale and reduced motion.

Use the app’s shared notification helper. Emit one correctly typed outcome per action from the owning surface. Preserve inline validation.

For Flutter implementation, read the [implementation notes](references/flutter.md).

## Verification

Check contrast, text scaling, existing theme variants and one outcome per success or failure.
