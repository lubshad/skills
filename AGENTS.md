# Workspace rules

## Choose guidance

1. Identify the changed behavior and target from the request, project instructions, manifests and a comparable feature. In a mixed workspace, do this per component. Read `project-connections.md` before locating connected apps or using project paths, URLs, ports, environment settings or deployment targets.
2. Read the matching behavior skills below. Each skill table entry means `.agents/skills/<name>/SKILL.md`. Apply only branches affected by this change. Copy edits alone do not trigger layout, form or data work.
3. Use shared preferences as defaults. Follow established project conventions when they differ unless the user explicitly overrides that preference. Security, permissions, data integrity, release gates and workspace constraints remain mandatory. Reading a procedure grants no authority to deploy, migrate or destroy data.
4. For implementation, follow matching framework and project references linked from the skill. Skip unrelated examples. Without a matching reference, use the project's own tools and patterns. A new framework alone does not require a new skill. If no behavior matches, use `skill-updates.md`.

## Required branches

- New or visually changed UI and working-prototype integration: read `frontend-design-consistency.md` first. Layout, safe areas and PWAs add `frontend-device-layout.md` before prototype or implementation guidance.
- Admin: start with `frontend-admin-panels.md`. Listings add `frontend-listing-screens.md` and `frontend-ui-states.md`. Details add `frontend-forms.md`, `frontend-ui-states.md`, then `frontend-admin-detail-pages.md`. Add the matching dynamic skill only for generated fields.
- Client transport or credentials: `frontend-api-client.md` first. Frappe auth adds `frappe-api-contracts.md`. Multiple remote calls add `api-parallelization.md`.
- Backend external calls and long work: apply `backend-async-work.md`. Persist local intent first and run in the background unless synchronous behavior is explicitly required.
- Flutter code changes always include `flutter-linting.md`. Next.js page edits include `frontend-page-performance.md`. For Frappe Python use `frappe-python.md`; for Frappe notifications include `frappe-notification-log.md` on both client and server. Frappe pushed list changes add `frappe-listing-realtime.md`; cross-origin Frappe sockets add `setup-frappe-realtime.md` before deployment guidance.
- For project PR watchers read `project-connections.md` first, discover connected repositories and confirm the authorized scope. For live ERP project work read `erp-assistant.md` before `project-manager.md`. Pipecat deployment also requires `github-actions-deployment.md`.

## Workspace

Use short, direct English. For large checkouts, test environments, downloads or quota issues follow `.automation/storage.md` and use disk-backed scratch. For long commands prefer the shell tool's background mode when available over shell detachment.

## Skills

### Shared engineering

| Skill | Trigger |
|---|---|
| `api-parallelization.md` | Multiple API calls or remote loads |
| `app-architecture.md` | Feature boundaries and module ownership |
| `backend-api-contracts.md` | Endpoints, serializers and compatibility |
| `backend-async-work.md` | External calls, jobs and retries |
| `backend-file-access.md` | Uploads and protected downloads |
| `backend-realtime.md` | Server events and client subscriptions |
| `event-based-refresh.md` | Refresh independent views after save |
| `project-scaffolding.md` | New apps and safe local restart |

### Frontend

| Skill | Trigger |
|---|---|
| `frontend-admin-detail-pages.md` | Record pages, sidebars, tabs and saves |
| `frontend-admin-panels.md` | Back-office workflows and density |
| `frontend-api-client.md` | Transport, credentials and session expiry |
| `frontend-auth-entry-ui.md` | Login, signup and account entry |
| `frontend-button-clicks.md` | Action focus and haptics |
| `frontend-carousels.md` | Slides, swipe and autoplay |
| `frontend-components.md` | Shared controls and component boundaries |
| `frontend-country-code-picker.md` | Dial code selection |
| `frontend-design-consistency.md` | Visual changes or prototype integration |
| `frontend-device-layout.md` | Responsive layout, safe areas, PWA zoom and scrolling |
| `frontend-dummy-data.md` | Development autofill |
| `frontend-dynamic-listing-fields.md` | Schema-driven columns, filters and sorting |
| `frontend-dynamic-tabs-fields.md` | Schema-driven forms and visibility |
| `frontend-forms.md` | Inputs, validation, selectors and submission |
| `frontend-interaction-patterns.md` | Destructive actions, dialogs, Escape and recovery |
| `frontend-listing-screens.md` | Collections, search, pagination and bulk actions |
| `frontend-mobile-app-prototyping.md` | Browser prototypes with journey review or device frames |
| `frontend-page-performance.md` | First paint, slow navigation and Next.js page edits |
| `frontend-phone-auth.md` | Phone registration, OTP and resend |
| `frontend-routing.md` | Routes, guards, redirects and deep links |
| `frontend-state-management.md` | State ownership and async transitions |
| `frontend-theming.md` | Tokens, fonts, motion and feedback |
| `frontend-ui-states.md` | Loading, empty, error and retry |
| `frontend-video-player-controls.md` | Playback, idle and control visibility |
| `iterative-ui-refinement.md` | Screenshot reviews, repeated visual fixes, responsive proportions or matching styles across screens |

### Specialized implementation

| Skill | Trigger |
|---|---|
| `flutter-admin-branding.md` | Admin logos, shell and PWA identity |
| `flutter-android-release.md` | Play Store signing, bundles and Fastlane |
| `flutter-app-release-gates.md` | Update or maintenance gates and new mobile release pipelines |
| `flutter-color-icon-picker.md` | Frappe colors, icons and sidebar SVGs |
| `flutter-deploy.md` | Branch promotion and version helpers |
| `flutter-document-approval.md` | Linked file preview and approval |
| `flutter-ios-release.md` | TestFlight, App Store and Xcode Cloud |
| `flutter-linting.md` | Every Flutter code change |
| `flutter-mobile-branding.md` | Mobile icons, launch screens and identity |
| `flutter-utilities.md` | Startup, WebViews, environment and launchers |
| `flutter-web-deployment.md` | Web build, sync and hosting |
| `frappe-api-contracts.md` | External clients and device authentication |
| `frappe-app-branding.md` | Desk, login, website, print and email |
| `frappe-app-navigation.md` | Desktop Icons or Workspace Sidebars — same-turn migration required |
| `frappe-async-external-apis.md` | Queueing external or long work |
| `frappe-backup.md` | Remote backup and local restore |
| `frappe-customizations.md` | DocTypes, patches and exports |
| `frappe-deployment.md` | Bench deployment and branch promotion |
| `frappe-document-approval-flow.md` | Document verification and approval audit |
| `frappe-file-images.md` | Attachments and signed URLs |
| `frappe-list-filters.md` | Native Desk filters |
| `frappe-listing-realtime.md` | Push updates to mounted listings |
| `frappe-notification-log.md` | Notification Log producers and consumers |
| `frappe-python.md` | Python changes, reviews and pushes |
| `frappe-realtime-updates.md` | Document and job notifications |
| `nextjs-deployment.md` | Next.js hosting, PM2 and runtime configuration |
| `setup-frappe-realtime.md` | Cross-origin Socket.IO and proxies |
| `setup-frappe-server.md` | Bench, sites and supporting services |

### Operations and workflow

| Skill | Trigger |
|---|---|
| `background-shell-watch.md` | Session-bound terminal watch |
| `collect.md` | Explicit @collect only |
| `erp-assistant.md` | Live CoreAxis ERP via MCP |
| `fight-for-merge.md` | Follow named PRs through merge |
| `github-actions-deployment.md` | CI, releases, SSH and promotions |
| `penpot-solution-design.md` | Penpot diagrams and prototypes |
| `pipecat-self-hosting.md` | Bot hosting with systemd or Compose |
| `project-connections.md` | App mappings, sites, ports and environments |
| `project-manager.md` | Live ERP task health and deadlines |
| `project-pr-watcher.md` | Scheduled project PR review and merge |
| `screen-recording.md` | App walkthroughs and recordings |
| `skill-updates.md` | Catalog edits or uncovered behavior |
| `visual-explainer.md` | Diagram-first explanations and plans |

### Legacy names (explicit references only)

| Skill | Trigger |
|---|---|
| `admin-panels.md` | Admin UI |
| `country-code-picker.md` | Dial codes |
| `frontend-strategy.md` | Frontend guidance |
| `login-screen-ui.md` | Auth entry |

## Visual Planning with Default Agents

- Use `visual-explainer.md` with the default Plan and Build agents for collaborative planning and diagram-first explanations. No custom visual planning agent is required.
- In Plan, inspect relevant source and discuss recommendations, alternatives, and visual structure in the conversation. Plan mode remains read-only outside its permitted plan directory; the skill does not expand its permissions.
- Switch to Build to create or update project visual documentation when requested. A documentation request does not authorize application changes, deployments, or migrations; plan approval is not implementation authorization.

## Completion Evidence

- PR reviews focus on confirmed major code issues, not broad QA or optional manual
  acceptance checks. See `project-pr-watcher.md` and `.automation/review-scope.md`.
  Implementation checks do not create PR merge gates. Missing optional
  screen-reader/audio/device/browser/local-tool verification is a nonblocking note,
  not a defect or an author task. Preserve repository-required CI, explicit owner
  gates, branch protections and release safety. Never claim an unrun check passed.

- Report checks actually run, their results, and relevant checks left unverified. Do not describe a planned check as passed.
- UI changes: check affected interactions, keyboard operation, and relevant viewport sizes; copy-only changes need not trigger unrelated interaction testing.
- API changes: check permissions, invalid inputs, and the response contract. Background-job changes also check enqueue/commit ordering, observable failure state, and retry safety where applicable.
- Deployment work: distinguish workflow started, build passed, deployment completed, and live behavior verified. Report only the stages supported by evidence.

## Catalog Quality

Validate the skill catalog after changing skills or `.agents/AGENTS.md`:

```sh
PYTHONDONTWRITEBYTECODE=1 python3 .agents/scripts/validate_skills.py
PYTHONDONTWRITEBYTECODE=1 python3 .agents/scripts/validate_skill_scenarios.py
PYTHONDONTWRITEBYTECODE=1 python3 -m unittest discover -s .agents/scripts -p 'test_*.py'
```

The catalog validator fails structural problems and reports content-quality warnings. Scenario checks validate active references and explicit required/forbidden skill and action expectations. See `.agents/skills/routing-scenarios.md` for the schema and limitations; these checks do not evaluate model prompt understanding.
