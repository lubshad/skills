# Generators and local tooling

- Frappe: `bench new-app <app> [--no-git]`, authorized `bench new-site` with required admin/database settings, then site `install-app`.
- Flutter: `flutter create --org <domain> --platforms <list> <app>` (example com.coreaxis/android,ios,web), then `app-architecture.md`.
- Next.js: `npx create-next-app@latest <name> --ts --tailwind --eslint --app --src-dir --use-npm --import-alias "@/*"`, then `app-architecture.md`.
- React: Vite `npm create vite@latest <name> -- --template react-ts`, not CRA; install/configure needed lint/Tailwind tooling.

Verify process identity/cwd and framework lock ownership, including an existing instance on another port. Stored PIDs may be stale; port ownership alone proves nothing. Next.js lock formats vary by installed version (`.next/dev/lock` is one example). Handle parent/child respawn/lock lifetime; no broad node/Next kills, unrelated Flutter daemons/device sessions, or deleting held locks.

Flutter flags/ports/device behavior also follow `flutter-utilities.md`; mobile restart scope is selected app/device. This is local development policy, not production restart authority.
