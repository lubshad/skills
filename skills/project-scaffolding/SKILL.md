---
name: project-scaffolding
description: Use when bootstrapping applications or creating/updating local development launchers and restart scripts.
---

# Project Scaffolding

**Generate, then organize.** Verify installed CLI versions and use official noninteractive generators rather than manual boilerplate.

For Frappe, Flutter, Next.js or React use the [generator and launcher notes](references/generators.md). For other stacks follow the installed CLI and project conventions.

Build the generated template or start its dev server to verify a new scaffold; this exception does not justify running unrelated existing apps.

## Safe local restart

Launchers restart **only their app**, not production or shared services. Canonicalize app paths relative to the script, quote paths, and forward supported arguments through wrappers. Reuse one shared launcher and `exec` the final foreground command.

Verify process identity, working directory and lock ownership across ports. A PID or occupied port alone is insufficient. Account for child processes and respawn. Leave unrelated processes and held locks intact.

Gracefully stop, wait with a bound, and verify exit before replacement. Timeout fails nonzero with PID/app details rather than force-killing or starting duplicates. An unrelated effective-port owner stays running; report conflict, never silently switch ports. Check inspection tools and declared-shell/OS compatibility before cleanup.

Limit mobile restarts to the selected app and device. Production restarts require separate authorization.

## Verification

Syntax-check declared shells **and run changed launchers**. Test clean/repeated start with new PID, existing different-port/held-lock instance, unrelated port owner, forwarded overrides, missing tools, stale PID, bounded shutdown failure, alternate cwd/spaced paths, and intended responding URL without already-running warnings.
