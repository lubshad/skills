#!/usr/bin/env bash
set -euo pipefail

SCRIPT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"

BENCH_ROOT="$SCRIPT_DIR"
while [[ "$BENCH_ROOT" != "/" ]]; do
  if [[ -d "$BENCH_ROOT/sites" && -d "$BENCH_ROOT/apps" ]]; then
    break
  fi
  BENCH_ROOT="$(dirname "$BENCH_ROOT")"
done

if [[ "$BENCH_ROOT" == "/" ]]; then
  BENCH_ROOT="$(cd "$SCRIPT_DIR/../.." && pwd)"
  printf 'Warning: Could not detect bench root by markers; falling back to %s\n' "$BENCH_ROOT" >&2
fi

EXECUTE=0
REMOTE_USER="frappe"
REMOTE_HOST=""
SSH_PORT="22"
SSH_KEY="$BENCH_ROOT/personal"
REMOTE_BENCH_PATH=""
LOCAL_BENCH_PATH="$BENCH_ROOT"
REMOTE_SITE=""
LOCAL_SITE=""
WITH_FILES=0
FRESH_BACKUP=0
REUSE_ONLY=0
SYNC_CONFIG=1
CONFIG_KEYS=()
ADMIN_PASSWORD="admin"
MARIADB_ROOT_USERNAME=""
MARIADB_ROOT_PASSWORD=""

usage() {
  cat <<'USAGE'
Usage:
  sync_server_data.sh --remote-site SITE --local-site SITE [options]

Sync a remote Frappe site from the latest existing database/config backup.
With --with-files, take a fresh remote backup and also restore uploaded files.
Downloads go into the local site's private/backups directory by default.

Defaults to dry-run. Add --execute to run.

Required:
  --remote-site SITE        Remote site name, e.g. example.com
  --local-site SITE         Local site name, e.g. example.localhost

Options:
  --execute                 Run commands instead of printing them
  --host HOST               SSH server host/IP (default: --remote-site)
  --remote-host HOST        Alias for --host
  --remote-user USER        Remote SSH login user (default: frappe)
  --ssh-key PATH            SSH private key path (default: <bench_root>/personal)
  --ssh-port PORT           SSH port (default: 22)
  --remote-bench PATH       Remote bench path (default: /home/frappe/frappe-bench)
  --local-bench PATH        Local bench root (default: auto-detected from script location)
  --fresh-backup            Create a new remote database/config backup before sync
  --with-files              Take a fresh remote backup and restore uploaded files
  --skip-files              Use database/config only (default)
  --skip-backup             Reuse an existing database backup (default)
  --skip-config             Retain local configuration (skip encryption key sync)
  --config-key KEY          Also sync this application setting (repeatable)
  --admin-password PASS     Local admin password for new site (default: admin)
  --mariadb-root-username USER
                            Local MariaDB administrator username (omit to be prompted)
  --mariadb-root-password PASS
                            Local MariaDB administrator password (omit to be prompted)
  -h, --help                Show this help

Examples:
  sync_server_data.sh --remote-site luxeo.coreaxissolutions.in --local-site luxeo.localhost
  sync_server_data.sh --execute --remote-site masarbackend.conceptiqs.com --local-site masar.localhost
USAGE
}

fail() {
  printf 'Error: %s\n' "$1" >&2
  exit 1
}

quote() {
  printf '%q' "$1"
}

ssh_target() {
  printf '%s@%s' "$REMOTE_USER" "$REMOTE_HOST"
}

remote_capture() {
  local command="$1"
  local args=(-p "$SSH_PORT")
  if [[ -n "$SSH_KEY" ]]; then
    args+=(-i "$SSH_KEY")
  fi
  local target output status attempt
  target="$(ssh_target)"
  for attempt in 1 2; do
    if output="$("$TIMEOUT_BIN" -k 2s 30s ssh -n -o ControlPath=none "${args[@]}" "$target" "bash -lc $(quote "$command")")"; then
      printf '%s' "$output"
      return 0
    else
      status=$?
    fi
    case "$status" in
      124|137) ;;
      *) return "$status" ;;
    esac
    printf 'SSH lookup timed out on %s (attempt %d/2): %s\n' "$target" "$attempt" "$command" >&2
  done
  return "$status"
}

local_exec() {
  local description="$1"
  local command="$2"

  if [[ "$EXECUTE" -eq 1 ]]; then
    printf '+ %s\n' "$description"
    eval "$command"
  else
    printf '[dry-run] %s\n' "$description"
    printf '  %s\n' "$command"
  fi
}

require_local_tools() {
  command -v ssh >/dev/null 2>&1 || fail "ssh is required on the local machine"
  command -v scp >/dev/null 2>&1 || fail "scp is required on the local machine"
  if [[ "$EXECUTE" -eq 1 ]]; then
    TIMEOUT_BIN="$(command -v gtimeout || command -v timeout)" || fail "Install coreutils for the SSH lookup timeout"
  fi
  if [[ -n "$SSH_KEY" && ! -f "$SSH_KEY" ]]; then
    fail "SSH key not found: $SSH_KEY"
  fi
}

ensure_bench_in_path() {
  if ! command -v bench >/dev/null 2>&1; then
    for _d in "$HOME/.local/bin" "$HOME/Library/Python/3.9/bin"; do
      if [[ -x "$_d/bench" ]]; then
        export PATH="$PATH:$_d"
        break
      fi
    done
  fi
  command -v bench >/dev/null 2>&1 || fail "bench not found. Install with: pip3 install frappe-bench"
}

require_values() {
  local missing=()
  [[ -n "$REMOTE_SITE" ]] || missing+=("--remote-site is required")
  [[ -n "$LOCAL_SITE" ]] || missing+=("--local-site is required")
  if ((${#missing[@]})); then
    printf 'Error: %s\n' "${missing[@]}" >&2
    usage >&2
    exit 1
  fi
}

while [[ $# -gt 0 ]]; do
  case "$1" in
    --execute)
      EXECUTE=1
      shift
      ;;
    --host|--remote-host)
      [[ -n "${2:-}" && "$2" != -* ]] || fail "$1 requires a host"
      REMOTE_HOST="${2:-}"
      shift 2
      ;;
    --remote-user)
      REMOTE_USER="${2:-}"
      shift 2
      ;;
    --ssh-key)
      SSH_KEY="${2:-}"
      SSH_KEY="${SSH_KEY/#\~/$HOME}"
      shift 2
      ;;
    --ssh-port)
      SSH_PORT="${2:-}"
      shift 2
      ;;
    --remote-site)
      REMOTE_SITE="${2:-}"
      shift 2
      ;;
    --local-site)
      LOCAL_SITE="${2:-}"
      shift 2
      ;;
    --remote-bench)
      REMOTE_BENCH_PATH="${2:-}"
      shift 2
      ;;
    --local-bench)
      LOCAL_BENCH_PATH="${2:-}"
      shift 2
      ;;
    --skip-files)
      WITH_FILES=0
      shift
      ;;
    --with-files)
      WITH_FILES=1
      shift
      ;;
    --fresh-backup)
      FRESH_BACKUP=1
      shift
      ;;
    --skip-backup)
      REUSE_ONLY=1
      shift
      ;;
    --skip-config)
      SYNC_CONFIG=0
      shift
      ;;
    --config-key)
      [[ -n "${2:-}" && "$2" != --* ]] || fail "--config-key requires a key"
      CONFIG_KEYS+=("$2")
      shift 2
      ;;
    --admin-password)
      ADMIN_PASSWORD="${2:-}"
      shift 2
      ;;
    --mariadb-root-password)
      MARIADB_ROOT_PASSWORD="${2:-}"
      shift 2
      ;;
    --mariadb-root-username)
      MARIADB_ROOT_USERNAME="${2:-}"
      shift 2
      ;;
    --retention-days)
      fail "Set keep_backups_for_hours in the local Frappe configuration instead of --retention-days"
      ;;
    -h|--help)
      usage
      exit 0
      ;;
    *)
      fail "unknown argument: $1"
      ;;
  esac
done

if [[ -z "$REMOTE_HOST" ]]; then
  REMOTE_HOST="$REMOTE_SITE"
fi

require_values
[[ "$REMOTE_SITE" =~ ^[A-Za-z0-9_][A-Za-z0-9_.-]*$ && "$LOCAL_SITE" =~ ^[A-Za-z0-9_][A-Za-z0-9_.-]*$ ]] || \
  fail "Remote and local sites must be site names, not paths"
if (( FRESH_BACKUP && REUSE_ONLY )); then
  fail "--fresh-backup cannot be combined with --skip-backup"
fi
if [[ "$WITH_FILES" -eq 1 && "$REUSE_ONLY" -eq 1 ]]; then
  fail "--with-files takes a fresh backup and cannot be combined with --skip-backup"
fi
if [[ "$SYNC_CONFIG" -eq 0 && ${#CONFIG_KEYS[@]} -gt 0 ]]; then
  fail "--config-key cannot be combined with --skip-config"
fi
if [[ "$SYNC_CONFIG" -eq 1 ]]; then
  command -v python3 >/dev/null 2>&1 || fail "python3 is required for configuration sync"
fi

if [[ -z "$MARIADB_ROOT_USERNAME" ]]; then
  printf 'MySQL administrative username: ' >&2
  IFS= read -r MARIADB_ROOT_USERNAME || fail "MySQL administrative username is required"
fi
[[ -n "$MARIADB_ROOT_USERNAME" ]] || fail "MySQL administrative username is required"

if [[ -z "$MARIADB_ROOT_PASSWORD" ]]; then
  printf 'MySQL password for %s: ' "$MARIADB_ROOT_USERNAME" >&2
  IFS= read -r -s MARIADB_ROOT_PASSWORD || fail "MySQL administrative password is required"
  printf '\n' >&2
fi
[[ -n "$MARIADB_ROOT_PASSWORD" ]] || fail "MySQL administrative password is required"

require_local_tools

if [[ -z "$REMOTE_BENCH_PATH" ]]; then
  REMOTE_BENCH_PATH="/home/$REMOTE_USER/frappe-bench"
fi

if [[ "$EXECUTE" -eq 1 ]]; then
  ensure_bench_in_path
fi

if [[ ! "$SSH_KEY" = /* ]]; then
  SSH_KEY="$BENCH_ROOT/$SSH_KEY"
fi

if [[ ! -f "$SSH_KEY" ]]; then
  fail "SSH key not found: $SSH_KEY"
fi

LOCAL_SITE_DIR="$LOCAL_BENCH_PATH/sites/$LOCAL_SITE"

if [[ "$EXECUTE" -eq 0 ]]; then
  printf 'Dry-run mode. Re-run with --execute to sync.\n\n'
fi

printf '=======================================\n'
printf 'Frappe Site Sync\n'
printf 'Remote: %s@%s (%s)\n' "$REMOTE_USER" "$REMOTE_HOST" "$REMOTE_SITE"
printf 'Local : %s\n' "$LOCAL_SITE"
printf '=======================================\n'

BACKUP_SSH_TARGET="$(ssh_target)"
SCP_ARGS=(-P "$SSH_PORT")
if [[ -n "$SSH_KEY" ]]; then
  SCP_ARGS+=(-i "$SSH_KEY")
fi

if [[ "$EXECUTE" -eq 0 ]]; then
  if [[ "$WITH_FILES" -eq 1 ]]; then
    printf '[dry-run] Would take a fresh remote backup with --with-files and restore both upload archives.\n'
  elif (( FRESH_BACKUP )); then
    printf '[dry-run] Would take a fresh remote database backup; local uploads would stay untouched.\n'
  else
    printf '[dry-run] Would reuse the latest existing remote database backup; local uploads would stay untouched.\n'
  fi
  if [[ "$SYNC_CONFIG" -eq 1 ]]; then
    printf '[dry-run] Would download and validate the configuration paired with the database.\n'
  fi
  printf '[dry-run] Would save downloads in the local Frappe backup directory (default: %s/private/backups).\n' "$LOCAL_SITE_DIR"
  printf '[dry-run] Would restore the local database, migrate, clear cache, then run Frappe backup cleanup (default: 23 hours).\n'
  exit 0
fi

# Frappe v16 treats non-files as expired and calls os.remove on directories.
# Limit the workaround to this CLI process; keep Frappe's age policy for files.
backup_bench() {
  local directory=$1 entry
  shift
  for entry in "$directory"/* "$directory"/.[!.]* "$directory"/..?*; do
    [[ -e "$entry" || -L "$entry" ]] || continue
    [[ -f "$entry" && ! -L "$entry" ]] && continue
    printf 'Protecting non-file entries during backup cleanup in %s\n' "$directory" >&2
    (
      local python="$PWD/env/bin/python"
      cd sites || exit 1
      "$python" -c '
import os
from frappe.utils import backups, bench_helper

original = backups.is_file_old
def expired(path, *args, **kwargs):
    return os.path.isfile(path) and not os.path.islink(path) and original(path, *args, **kwargs)

backups.is_file_old = expired
bench_helper.main()
' frappe "$@"
    )
    return $?
  done
  bench "$@"
}

REMOTE_CONTEXT="cd $(quote "$REMOTE_BENCH_PATH") && backup_dir=\$(bench --site $(quote "$REMOTE_SITE") execute frappe.utils.backups.get_backup_path) && [[ -n \"\$backup_dir\" ]] || exit 1
[[ \"\$backup_dir\" = /* ]] || backup_dir=\"\$PWD/sites/\$backup_dir\""

if (( WITH_FILES || FRESH_BACKUP )); then
  files_flag=""
  if (( WITH_FILES )); then
    files_flag="--with-files"
  fi
  printf '+ Taking fresh backup %s on %s\n' "$files_flag" "$BACKUP_SSH_TARGET"
  # Explicit filenames identify this invocation, even if scheduled backups overlap.
  REMOTE_BACKUP_CMD="$(declare -f backup_bench)
$REMOTE_CONTEXT
set -e
umask 077
mkdir -p -- \"\$backup_dir\"
prefix=\"\$backup_dir/\$(date +%Y%m%d_%H%M%S)_\$\$-$(quote "${REMOTE_SITE//./_}")-\"
backup_bench \"\$backup_dir\" --site $(quote "$REMOTE_SITE") backup $files_flag \
  --backup-path-db \"\${prefix}database.sql.gz\" \
  --backup-path-conf \"\${prefix}site_config_backup.json\" \
  --backup-path-files \"\${prefix}files.tar\" \
  --backup-path-private-files \"\${prefix}private-files.tar\" >&2
printf '%s\n' \"\$prefix\""
  SSH_ARGS=(-p "$SSH_PORT" -i "$SSH_KEY")
  BACKUP_PREFIX="$(ssh -n "${SSH_ARGS[@]}" "$BACKUP_SSH_TARGET" "bash -lc $(quote "$REMOTE_BACKUP_CMD")")" || \
    fail "Could not take a fresh backup on $BACKUP_SSH_TARGET"
else
  printf '+ Finding the latest existing backup on %s\n' "$BACKUP_SSH_TARGET"
  BACKUP_PREFIX="$(remote_capture "$REMOTE_CONTEXT
export LC_ALL=C
shopt -s nullglob
backups=(\"\$backup_dir\"/*-$(quote "${REMOTE_SITE//./_}")-database.sql.gz)
for ((i=\${#backups[@]}-1; i>=0; i--)); do
  db=\${backups[i]}
  prefix=\${db%database.sql.gz}
  [[ -s \"\$db\" ]] || continue
  if [[ $SYNC_CONFIG -eq 0 || -s \"\${prefix}site_config_backup.json\" ]]; then
    printf '%s\n' \"\$prefix\"
    break
  fi
done")" || fail "Could not list existing backups on $BACKUP_SSH_TARGET"
fi
[[ "$BACKUP_PREFIX" = /* && "$BACKUP_PREFIX" = *- && "$BACKUP_PREFIX" != *$'\n'* ]] || \
  fail "No usable database backup found. Check the database and matching site configuration. Use --fresh-backup without --skip-backup to create a new pair."

# Stage downloads privately before starting a local restore or creating a site.
STAGING_DIR="$(mktemp -d "$LOCAL_BENCH_PATH/sites/.sync-download.XXXXXX")"
trap 'rm -rf -- "$STAGING_DIR"' EXIT
download_backup() {
  local remote_path="${BACKUP_PREFIX}$1" destination
  destination="$STAGING_DIR/$(basename "$remote_path")"
  scp "${SCP_ARGS[@]}" "$BACKUP_SSH_TARGET:$remote_path" "$destination" >&2 || \
    fail "Could not download the matching $1 backup"
  [[ -s "$destination" ]] || fail "Downloaded $1 backup is empty"
  chmod 600 "$destination"
  printf '%s\n' "$destination"
}

LOCAL_DB="$(download_backup database.sql.gz)"
gzip -t -- "$LOCAL_DB" || fail "Database backup is not a readable gzip file"
if [[ "$SYNC_CONFIG" -eq 1 ]]; then
  LOCAL_CONFIG="$(download_backup site_config_backup.json)"
  CONFIG_ARGS=(--remote "$LOCAL_CONFIG" --local "$LOCAL_SITE_DIR/site_config.json")
  if (( ${#CONFIG_KEYS[@]} > 0 )); then
    for key in "${CONFIG_KEYS[@]}"; do
      CONFIG_ARGS+=(--key "$key")
    done
  fi
  python3 "$SCRIPT_DIR/sync_site_config.py" validate "${CONFIG_ARGS[@]}" || \
    fail "Configuration validation failed. Repair the remote configuration or use --skip-config to retain the local configuration."
fi
if [[ "$WITH_FILES" -eq 1 ]]; then
  LOCAL_PUBLIC="$(download_backup files.tar)"
  LOCAL_PRIVATE="$(download_backup private-files.tar)"
  mkdir -- "$STAGING_DIR/public" "$STAGING_DIR/private"
  tar -xf "$LOCAL_PUBLIC" -C "$STAGING_DIR/public" --strip-components 4
  tar -xf "$LOCAL_PRIVATE" -C "$STAGING_DIR/private" --strip-components 4
fi

DATABASE_ADMIN_FLAGS="--mariadb-root-username $(quote "$MARIADB_ROOT_USERNAME")"
if [[ -n "$MARIADB_ROOT_PASSWORD" ]]; then
  DATABASE_ADMIN_FLAGS="$DATABASE_ADMIN_FLAGS --mariadb-root-password $(quote "$MARIADB_ROOT_PASSWORD")"
fi

local_exec "Ensuring bench is running" "
  cd $(quote "$LOCAL_BENCH_PATH")
  if ! pgrep -f 'bench start' >/dev/null 2>&1; then
    bench start >/dev/null 2>&1 &
    sleep 5
  fi
"

if [[ ! -f "$LOCAL_SITE_DIR/site_config.json" ]]; then
  local_exec "Creating local site: $LOCAL_SITE" "cd $(quote "$LOCAL_BENCH_PATH") && bench new-site $(quote "$LOCAL_SITE") --admin-password $(quote "$ADMIN_PASSWORD") $DATABASE_ADMIN_FLAGS"
fi

LOCAL_BACKUP_DIR="$(cd "$LOCAL_BENCH_PATH" && bench --site "$LOCAL_SITE" execute frappe.utils.backups.get_backup_path)" || \
  fail "Could not resolve the local Frappe backup directory"
[[ -n "$LOCAL_BACKUP_DIR" && "$LOCAL_BACKUP_DIR" != *$'\n'* ]] || fail "Invalid local Frappe backup directory"
if [[ "$LOCAL_BACKUP_DIR" != /* ]]; then
  LOCAL_BACKUP_DIR="$LOCAL_BENCH_PATH/sites/$LOCAL_BACKUP_DIR"
fi
mkdir -p -- "$LOCAL_BACKUP_DIR"
printf '+ Saving backups in %s\n' "$LOCAL_BACKUP_DIR"
mv -f -- "$LOCAL_DB" "$LOCAL_BACKUP_DIR/"
LOCAL_DB="$LOCAL_BACKUP_DIR/$(basename "$LOCAL_DB")"

if [[ "$SYNC_CONFIG" -eq 1 ]]; then
  mv -f -- "$LOCAL_CONFIG" "$LOCAL_BACKUP_DIR/"
  CONFIG_ARGS[1]="$LOCAL_BACKUP_DIR/$(basename "$LOCAL_CONFIG")"
  python3 "$SCRIPT_DIR/sync_site_config.py" backup "${CONFIG_ARGS[@]}"
fi
if [[ "$WITH_FILES" -eq 1 ]]; then
  mv -f -- "$LOCAL_PUBLIC" "$LOCAL_PRIVATE" "$LOCAL_BACKUP_DIR/"
fi

local_exec "Restoring database to $LOCAL_SITE" "cd $(quote "$LOCAL_BENCH_PATH") && bench --site $(quote "$LOCAL_SITE") restore $(quote "$LOCAL_DB") $DATABASE_ADMIN_FLAGS"

if [[ "$SYNC_CONFIG" -eq 1 ]]; then
  python3 "$SCRIPT_DIR/sync_site_config.py" apply "${CONFIG_ARGS[@]}"
fi

if [[ "$WITH_FILES" -eq 1 ]]; then
  for folder in public private; do
    mkdir -p -- "$LOCAL_SITE_DIR/$folder"
    rm -rf -- "$LOCAL_SITE_DIR/$folder/files"
    if [[ "$REMOTE_SITE" != files && "$REMOTE_SITE" != backups ]]; then
      rm -rf -- "$LOCAL_SITE_DIR/$folder/$REMOTE_SITE"
    fi
    mv -- "$STAGING_DIR/$folder" "$LOCAL_SITE_DIR/$folder/files"
  done
fi

local_exec "Running migrate on $LOCAL_SITE" "cd $(quote "$LOCAL_BENCH_PATH") && bench --site $(quote "$LOCAL_SITE") migrate"
local_exec "Clearing cache on $LOCAL_SITE" "cd $(quote "$LOCAL_BENCH_PATH") && bench --site $(quote "$LOCAL_SITE") clear-cache"

# Apply the same local path and retention policy as a normal Frappe backup.
local_exec "Applying Frappe backup retention on $LOCAL_SITE (23 hours by default)" \
  "cd $(quote "$LOCAL_BENCH_PATH") && backup_bench $(quote "$LOCAL_BACKUP_DIR") --site $(quote "$LOCAL_SITE") execute frappe.utils.backups.delete_temp_backups"

printf '\nDone: %s -> %s synced successfully\n' "$REMOTE_SITE" "$LOCAL_SITE"
