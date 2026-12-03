# GitHub Actions Deployment

Use this skill when creating or updating GitHub Actions workflows that build, release, or deploy code from this bench or its nested repositories.

## When To Apply

- Adding or editing workflow files under `.github/workflows/`
- Setting up CI/CD for `masarnext` or another deployable project in this workspace
- Creating branch-promotion scripts that trigger GitHub Actions deployments
- Explaining how a GitHub Actions deployment flow should work in this repo

## Flutter Mobile Release Gates During Deployment Setup

- When setting up GitHub Actions builds/releases/deployment for a new Flutter
  Android/iOS app backed by `flutter_utils`, read and apply
  `flutter-app-release-gates.md` as part of setup, not only when update UI is
  explicitly requested. Read the shared frontend prerequisites listed there
  before implementing the client integration.
- Inspect existing gates first. Implement missing startup/resume checks,
  bottom sheets, public-client integration, and regression tests; preserve an
  existing compliant implementation rather than creating a second one.
- Align the logical application identifier with push registration and the
  environment's Flutter Utils Settings. Document release versions (not build
  numbers), per-platform store links, and the operator configuration checklist.
- Keep development/internal-test and production API targets/policies separate.
  A successful CI upload is not proof a store release is approved or available
  to all users. Do not automatically raise Minimum Version, enable Force Update,
  or toggle maintenance from CI unless explicitly authorized with a safe rollout
  contract. Do not give a mobile build workflow backend admin credentials just
  to configure release policy.
- If the backend does not use `flutter_utils`, do not introduce it or unrelated
  release infrastructure solely because this deployment skill was triggered.

## Repo Boundary Rule

- Identify the actual Git repository before adding a workflow
- If the target project is a nested repo, place `.github/workflows/` inside that nested repo, not at the bench root
- For `next_apps/masarnext`, treat `next_apps/masarnext/` as the Git repo root unless repo inspection shows otherwise

## Workflow Pattern

### Two-environment deployments

- When explicitly requested, use `./deploy` for `development` with `development-backup`, and `./deploy --prod` for `production` with `production-backup`. Xealth follows this contract. Reject unknown flags rather than silently selecting a target.
- Provide distinct development and production workflows, GitHub environments, SSH configuration, public URLs, and non-cancelling concurrency groups. Manual dispatch must validate the matching deployment ref before checkout or SSH.
- When a development workflow explicitly requires the latest run to replace older runs, keep one stable concurrency group for that workflow's deployment target and set `cancel-in-progress: true`. Keep production and other targets out of that group. Cancelling a run does not undo an external publish that already completed.
- Scope each environment's credentials to that environment with `gh secret set <NAME> --env <environment>` and `gh variable set <NAME> --env <environment>`. Repository-scoped secrets are readable by every workflow regardless of its declared `environment`, so environment scope is what actually isolates the targets. Copy into the environment, verify a successful run, then delete the repository-scoped duplicate.
- Secrets are write-only through the API. Migrating a private key needs fresh key material from the operator; never substitute another environment's key or read a value back. Upload key material by piping a file rather than echoing it.
- Environment protection rules are billing-plan gated. Required reviewers and wait timers fail with HTTP 422 and custom branch policies fail with 404 on unsupported plans; check `protection_rules` is populated before describing an environment as protected.
- Never give a deployment workflow a hardcoded host, site, or public URL fallback that belongs to another environment. Require the variable so a misconfigured target fails at validation before contacting any host.
- Require a clean named source branch and reject both deployment branches and both backups as sources. Back up the selected target's previous OID before promotion, using explicit expected-OID force-with-lease protection for each ref update.
- Store non-sensitive configuration and the separate SSH-key secret at environment scope alongside the deploy target. Inspect existing GitHub entries before updating; do not overwrite unrelated production configuration or expose private key values.
- The Frappe `reference/frappe-deploy` implements this two-environment interface. Existing production-only apps and other target modes retain their contracts unless explicitly migrated; the legacy defaults below describe those apps.

- Existing production-only helpers default to promoting the source branch to `production`; the dual-environment Frappe reference instead defaults to `development` and requires `--prod` for production.
- Planned target-selection interface: `./deploy` uses `production` with `production-backup`; `./deploy --internaltest` will use `internaltest` with `internaltest-backup`. The backup must contain the selected target's previous ref, never another target's ref.
- The `--internaltest` flag is a future contract, not supported by current reference scripts. Implement it only when requested, with a matching workflow trigger and target-specific safety guards; preserve the default production behavior.
- Prefer `on.push.branches` for deployment branches and add `workflow_dispatch` for manual retries
- Use `paths` filters only when the release contract intentionally skips deployment for unrelated production-branch changes
- Use `concurrency` for production deploys to prevent overlapping releases
- Use GitHub `environment` for production workflows when the deploy has a stable public URL
- Fail fast on missing required secrets before the deploy step starts
- Android signing normally comes from secrets. For documented repository-signing exceptions, follow `flutter-android-release.md`. Keep the Play service-account JSON out of Git in all cases.
- Set explicit least-privilege workflow permissions, normally `contents: read`
- Set a finite job timeout

## Deployment Rules

- Build in GitHub Actions, not on a developer machine
- Deploy built artifacts, not an unbuilt source tree, unless the platform explicitly requires remote builds
- Prefer `actions/setup-node` with the project’s required Node version and npm cache
- Declare the package manager and exact version in `package.json` (for example, `"packageManager": "npm@11.6.2"`) and install that version in CI before `npm ci`. The lockfile generator and CI installer must use the same package-manager version to avoid optional-dependency and lockfile compatibility failures.
- For standalone Next.js deploys, sync only runtime artifacts such as `.next/standalone`, `.next/static`, `public/`, and the runtime launcher
- When a deployment needs `.env`, `.env.production`, or an equivalent environment file, use GitHub environment-scoped variables and secrets as the source of truth and generate the file in the workflow. Follow the environment-file contract below.
- Distinguish successful publishing from later artifact-retention failures. If a Play upload succeeded but `actions/upload-artifact` failed on storage quota, do not rerun the old release and upload its version code again. For redundant retained artifacts, remove the upload step when that fits the release contract; otherwise resolve quota/retention separately. Validate recovery at a new release commit with a new version code and report the old run as historically failed rather than rewriting its outcome.
- Do not deploy a developer's local or committed `.env.production` as authoritative configuration; deploy the validated file generated from the selected GitHub environment.

## GitHub-Managed Deployment Environment Files

- Apply this contract when adding or changing a deployment that consumes an environment file. It covers development and production independently; it does not require introducing an env file into an app that does not need one.
- Inventory the actual build-time and runtime variables used by the application and launcher. Store non-sensitive values in GitHub Variables and credentials/API keys in GitHub Secrets, scoped to the selected deployment environment. Document every required name and its purpose. Do not fall back to another environment or to a developer's local file when configuration is missing.
- Inspect existing GitHub entries before writing them; preserve unrelated values. Upload existing authorized credentials through stdin without displaying them. Ask for missing credential material rather than inventing it or silently reusing another app/environment's credentials. Permission to update workflow code alone does not authorize changing GitHub configuration or deploying.
- Generate the complete env file before the build when configuration affects compilation. Use the same resolved configuration for runtime deployment. Public frontend variables (for example `NEXT_PUBLIC_*`) are exposed in compiled browser assets even if stored as GitHub Secrets; never put private server credentials in those variables.
- Fail before build or SSH on missing required values or invalid configuration. Serialize values using a tested generator compatible with the application's dotenv parser and launcher. Prevent newline injection and shell evaluation; do not interpolate secret expressions directly into shell source or use `eval`. For shell-sourced files, safely encode values or reject unsupported characters explicitly.
- Use restrictive permissions (`umask 077` or mode `600`) for generated files. Do not print file contents or secret values, enable shell tracing around them, commit them, or include them in cached/uploaded build artifacts. Keep runtime secrets step-scoped where practical.
- Exclude `.env*` from general artifact rsync, especially `--delete` syncs. Upload the intended generated env file in a dedicated step to a restrictive temporary file on the same filesystem as the destination; atomically rename it after successful artifact sync and before process restart. Static browser apps consume compile-time configuration and do not need a server env upload unless their runtime explicitly uses it.
- Do not require a pre-existing remote env file for this managed flow. GitHub supplies its complete contents; manual server edits are overwritten on the next deployment. Coordinate migration of any existing server-only settings before enabling replacement so required credentials are not lost.
- Clean up injected runner env files and credentials with `if: always()`, including failure paths. Restart only after successful env installation, then check local and public health. Test env generation, replacement, permissions, missing values, quoting/injection rejection, target isolation, and sync/install/restart ordering without contacting production.
- A documented, explicitly approved server-managed exception may remain for a specific service. Preserve it during unrelated edits rather than silently migrating unknown secrets; do not treat legacy server-managed examples as the default for new workflows.

## SSH Deploy Rules

- Keep the private SSH key in GitHub Secrets, scoped to the deployment's environment. Prefer environment variables for non-sensitive values such as SSH host, SSH user, public URL, and optional port; use secrets for those values only when the deployment contract treats infrastructure metadata as confidential.
- Keep private keys scoped to only the validation and SSH setup steps; do not expose them as job-wide environment variables
- Write the private key to a temporary file in the runner and lock its permissions
- Identify whether the deployment endpoint uses direct SSH or Cloudflare Tunnel before configuring the runner. For tunnel SSH, read [Cloudflare Tunnel SSH](references/cloudflare-tunnel-ssh.md); use its proxy and pinned-host-key flow for both SSH and rsync. Preserve unrelated direct-SSH environments.
- Populate `known_hosts` with trusted server public keys and keep strict host-key checking enabled. Direct `ssh-keyscan` collects keys only from reachable SSH ports; verify collected fingerprints through a trusted channel. It cannot use an SSH `ProxyCommand` and is not the discovery path for tunnel-only endpoints.
- Verify required remote directories and runtime prerequisites before syncing files
- Restart the process manager only after a successful artifact sync
- Run a local remote health check after restart so the workflow fails on a broken deployment
- Require public health-check and GitHub environment URLs to be absolute `http://` or `https://` URLs, not bare hostnames.

## User-Owned Application Services

Use this pattern for long-running application services such as standalone Next.js or Node.js applications deployed over SSH:

- Default new deployments to a directory owned by the SSH deployment user, normally `$HOME/<app-name>`, instead of `/var/www/<app-name>`.
- Resolve `$HOME` on the remote server over SSH and then use the resulting absolute path for `ssh`, `rsync`, process-manager working directories, and deployed environment files. Do not construct `/home/<user>` because root and custom user homes differ.
- Keep application files, release artifacts, runtime environment files, and process-manager state owned by the deployment user. Routine deployments should not require `sudo`.
- Run PM2 or the selected process manager as the same deployment user. Install user-scoped tools under `$HOME/.local` when practical and include `$HOME/.local/bin` in non-interactive SSH `PATH`.
- Keep nginx virtual hosts, TLS certificates, firewall rules, and PM2/systemd boot registration as separate one-time server setup. Nginx proxies to the loopback application port and does not require application files under `/var/www`.
- Preserve an existing `/var/www`, `/opt`, or system-user layout when it is already deployed or explicitly required; do not migrate persisted production paths without approval.
- Install the GitHub-generated `.env.production` in the user-owned application root or active release location required by the runtime, using the atomic replacement contract above.

## Pipecat Systemd Deployments

- Read `pipecat-self-hosting.md` alongside this skill.
- Start from `reference/pipecat-systemd-production.yml` and copy `reference/pipecat-deploy` to the repository root as `deploy`. Rename generic `PIPECAT_*` secrets and variables only when an app prefix improves clarity.
- Deploy from `production`, keep `workflow_dispatch`, and use the root `deploy` helper for normal promotion.
- Existing Pipecat services with an explicitly retained server-managed `.env` contract keep that exception; routine releases sync only `server/bot.py`. For a new or authorized env-management migration, apply the GitHub-managed environment-file contract above while keeping dependencies and the virtual environment server-managed.
- Upload to a temporary filename, preserve `bot.py.previous`, and atomically replace the runtime file before restart.
- Use `systemctl --no-block restart`; never let an SSH session wait indefinitely for systemd shutdown or startup.
- Bound SSH, rsync, and curl independently. Print phase markers before preflight, upload, restart, local health, and public health.
- Poll both `systemctl is-active` and Pipecat's local `/status` endpoint, then verify the public HTTPS `/status` endpoint.
- On failure, print bounded `systemctl status` and `journalctl -n` output, restore `bot.py.previous`, and restart the service.

The generic Pipecat reference expects these required variables:

- `PIPECAT_REMOTE_PATH`
- `PIPECAT_SERVICE_NAME`
- `PIPECAT_PUBLIC_URL`

It expects these required secrets:

- `PIPECAT_SSH_HOST`
- `PIPECAT_SSH_USER`
- `PIPECAT_SSH_PRIVATE_KEY`

It supports optional `PIPECAT_SSH_PORT`, defaulting to `22`.

## Frappe Application Deployments

- Read `frappe-deployment.md` alongside this skill for Frappe-specific install, migration, build, and restart behavior.
- Start from `reference/frappe-production.yml` and rename its generic `FRAPPE_*` secrets and variables only when an app-specific prefix improves repository clarity.
- Add `deploy` from `reference/frappe-deploy` for dual-environment Frappe deployments, along with both target workflows. For production-only apps, adapt its target selection to preserve that app's existing contract.
- Deploy from dedicated target branches (`production`, plus `development` for dual-environment apps) and keep `workflow_dispatch` for guarded retries of the matching workflow.
- Initialize remote `production` and `production-backup` branches from the intended baseline before normal promotion begins.
- Use `deploy` as the normal release entry point: it backs up the selected remote target ref, then promotes the current clean branch with `--force-with-lease`.
- Keep deployment operations out of `deploy`; the selected deployment branch push triggers source sync, migration, restart, and health verification through its matching workflow.
- Do not create new Frappe `sync.sh` scripts or document manual rsync as the standard deployment path.
- Sync the checked-out app source into `<bench-dir>/apps/<app-name>`; Frappe editable installs intentionally deploy source rather than a standalone build artifact.
- Exclude repository metadata, workflow files, virtual environments, caches, and local credential files from rsync.
- Install the package with `env/bin/pip install -e apps/<app-name>`, normalize `sites/apps.txt`, install the app only when absent, migrate, optionally build app assets, and restart Bench.
- Keep `bench build --app <app-name>` opt-in unless the app has a concrete asset-build requirement.
- Add `$HOME/.local/bin` to `PATH` for non-interactive SSH sessions and load NVM only when first-time installation needs Node.js.
- Verify the public site after restart and let a failed health check fail the workflow.
- Never commit SSH private keys. Store deployment keys in GitHub environment or repository secrets and keep the private-key value step-scoped.

The generic Frappe reference expects these required variables:

- `FRAPPE_APP_NAME`
- `FRAPPE_SITE`

It expects these required secrets:

- `FRAPPE_SSH_HOST`
- `FRAPPE_SSH_USER`
- `FRAPPE_SSH_PRIVATE_KEY`

It supports optional `FRAPPE_SSH_PORT` and these optional variables:

- `FRAPPE_BENCH_DIR`, defaulting to `/home/frappe/frappe-bench`
- `FRAPPE_PUBLIC_URL`, defaulting to `https://<FRAPPE_SITE>` for the health check
- `FRAPPE_RUN_BUILD`, defaulting to `false`

## Flutter Static Web Deployments

- Xealth Admin is explicitly dual-target: default `./deploy` triggers development web on `adminpanel-dev.xealth.ca`, while `--prod` triggers existing production releases. Read `flutter-deploy.md` and `flutter-web-deployment.md` for target selection and app-specific configuration.
- Xealth Employee uses the same branch interface for Google Play internal vs production, not web hosting; read `flutter-android-release.md`. Both tracks intentionally share a Play concurrency group and signing/application identity.
- Xealth Voice Assistant also follows this branch interface; its dev workflow reuses the authorized production SSH-key secret as requested, but changes the host to `twilio-dev.xealth.ca`. Do not assume runtime provisioning or secret authorization has completed.

- Read `flutter-web-deployment.md` alongside this skill.
- Start from `reference/flutter-web-production.yml` and rename its generic
  `FLUTTER_WEB_*` secrets and variables to one consistent app prefix.
- Build the configured production entrypoint in Actions and sync only `build/web/`.
- Pass optional compile-time values through step-scoped secrets and
  `--dart-define`; never commit API keys to run scripts.
- Verify local and remote `index.html` before reporting deployment success.
- Do not restart or reload nginx after static artifact sync. Nginx reads the
  replaced files immediately; reload it only after a separately managed config change.
- Keep nginx, certbot, virtual-host, and TLS setup outside the deployment workflow.

The generic Flutter reference expects these required secrets:

- `FLUTTER_WEB_SSH_HOST`
- `FLUTTER_WEB_SSH_USER`
- `FLUTTER_WEB_SSH_PRIVATE_KEY`

It supports optional `FLUTTER_WEB_SSH_PORT`, `FLUTTER_WEB_REMOTE_PATH`, and
`FLUTTER_WEB_GOOGLE_MAPS_API_KEY` secrets plus `FLUTTER_WEB_TARGET` and
`FLUTTER_WEB_PUBLIC_URL` repository variables.

## MasarNext Defaults

- Deployment branch: `production`
- Promotion helper: `next_apps/masarnext/deploy`
- Workflow location: `next_apps/masarnext/.github/workflows/`
- Host: `masardevelopment.conceptiqs.com`
- Remote dir: `/var/www/masarnext`
- PM2 app: `masarnext`
- Runtime bind: `127.0.0.1:3000`
- Masar's active web repository is `next_apps/masar-nextjs/`. Both deployment workflows generate `.env.production` with `scripts/write-deployment-env.py` from environment-scoped `MASARNEXT_PROD_*` or `MASARNEXT_DEV_*` settings. The remote env file is replaced at `<REMOTE_APP_DIR>/.env.production`; `/var/www/masarnext` is the existing path, not a source of manually managed configuration.

## Coordination

- Use `nextjs-deployment.md` together with this skill for `masarnext` deployment work
- Use `project-connections.md` when hostnames, site URLs, or backend/frontend mappings matter
- For Frappe GitHub deployments, combine this skill's workflow and credential rules with `frappe-deployment.md` backend lifecycle rules
- For Pipecat bot production deployments, combine this skill with `pipecat-self-hosting.md`; use its Docker guidance only for an explicit existing Docker deployment

## Verification

- For dual-environment helpers, test default development selection and explicit `--prod`, target-specific backup refs, unknown flags, all four branch guards, and stale leases in a disposable local Git repository. Never push real deployment refs during tests.

- Confirm the workflow is inside the actual deployable Git repository.
- Parse or lint the workflow YAML when tooling is available.
- Run `bash -n deploy` and verify it refuses dirty worktrees, detached HEAD, `production`, and `production-backup`.
- Verify every referenced secret and variable is documented.
- Verify the declared package-manager version matches the CI setup and that its clean install command succeeds locally.
- For env-consuming deployments, verify environment-scoped variable/secret inventory, safe generation before build, explicit atomic runtime installation before restart, restrictive permissions, cleanup on failure, and preservation of unrelated credentials during migration. Do not describe a generated-file test as proof of a live deployment.
- For Frappe workflows, confirm private keys are step-scoped and local credential files are excluded from source sync.
- Run the same production build command locally when build flags, entrypoints,
  generated assets, or compile-time definitions change.
- Do not push the deployment branch as routine verification.
- Confirm Frappe deployment documentation points to `deploy` and GitHub Actions rather than a local sync wrapper.
- For Pipecat systemd workflows, confirm restart is non-blocking, every network operation is bounded, failure logs are finite, rollback is present, and local plus public health checks pass.
