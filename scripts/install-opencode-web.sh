#!/usr/bin/env bash
set -euo pipefail

usage() {
  cat <<'USAGE'
Usage: install-opencode-web.sh --public-host HOST [options]

  --public-host HOST  Required DNS name only, without https://, port or path.
  --user USER         Service account (default: invoking user)
  --group GROUP       Service group (default: account's primary group)
  --home PATH         Home directory (default: account's registered home)
  --work-dir PATH     Working directory (default: home)
  --bin PATH          OpenCode executable (default: HOME/.opencode/bin/opencode)
  --port PORT         Loopback port (default: 4096)
  --dry-run           Print the service without installing or prompting

Configure the Cloudflare public hostname to route to http://127.0.0.1:PORT.
This installer uses OpenCode v1 server authentication.
USAGE
}

fail() { printf '%s\n' "$1" >&2; exit 1; }

public_host=
OPENCODE_USER="$(id -un)"
OPENCODE_GROUP=
OPENCODE_HOME=
OPENCODE_WORK_DIR=
OPENCODE_BIN=
OPENCODE_PORT=4096
dry_run=0
while (($#)); do
  case "$1" in
    -h|--help) usage; exit 0 ;;
    --dry-run) dry_run=1; shift; continue ;;
    --public-host|--user|--group|--home|--work-dir|--bin|--port)
      [[ -n "${2:-}" && "$2" != --* ]] || fail "Missing value for $1" ;;
    *) fail "Unknown option: $1 (see --help)" ;;
  esac
  case "$1" in
    --public-host) public_host=$2 ;;
    --user) OPENCODE_USER=$2 ;;
    --group) OPENCODE_GROUP=$2 ;;
    --home) OPENCODE_HOME=$2 ;;
    --work-dir) OPENCODE_WORK_DIR=$2 ;;
    --bin) OPENCODE_BIN=$2 ;;
    --port) OPENCODE_PORT=$2 ;;
  esac
  shift 2
done

[[ -n "$public_host" ]] || fail 'Required: --public-host HOST (see --help)'
label='[a-zA-Z0-9]([a-zA-Z0-9-]{0,61}[a-zA-Z0-9])?'
[[ ${#public_host} -le 253 && "$public_host" =~ ^($label\.)+[a-zA-Z]{2,63}$ ]] ||
  fail 'Provide a DNS hostname only, without scheme, port or path.'
PUBLIC_URL="https://${public_host,,}"
[[ "$OPENCODE_PORT" =~ ^[1-9][0-9]{0,4}$ && "$OPENCODE_PORT" -le 65535 ]] ||
  fail 'Port must be between 1 and 65535.'
account='^[a-zA-Z_][a-zA-Z0-9_.-]*$'
[[ "$OPENCODE_USER" =~ $account ]] || fail 'Invalid service user.'
uid="$(id -u "$OPENCODE_USER")" || fail 'Unknown service user.'
[[ "$uid" != 0 ]] || fail 'Choose a non-root service account with --user.'
OPENCODE_GROUP="${OPENCODE_GROUP:-$(id -gn "$OPENCODE_USER")}"
[[ "$OPENCODE_GROUP" =~ $account ]] && getent group "$OPENCODE_GROUP" >/dev/null ||
  fail 'Invalid or unknown service group.'
OPENCODE_HOME="${OPENCODE_HOME:-$(getent passwd "$OPENCODE_USER" | cut -d: -f6)}"
OPENCODE_WORK_DIR="${OPENCODE_WORK_DIR:-$OPENCODE_HOME}"
OPENCODE_BIN="${OPENCODE_BIN:-$OPENCODE_HOME/.opencode/bin/opencode}"
# Only interpolate simple absolute paths into systemd and its shell command.
for path in "$OPENCODE_HOME" "$OPENCODE_WORK_DIR" "$OPENCODE_BIN"; do
  [[ "$path" =~ ^/[a-zA-Z0-9_./+-]+$ ]] || fail "Invalid absolute path: $path"
done
readonly SERVICE_FILE="/etc/systemd/system/opencode-web.service"
readonly ENV_FILE="/etc/opencode-web.env"

render_service() {
  cat <<UNIT
[Unit]
Description=OpenCode web interface
Documentation=https://opencode.ai/v1/docs/cli/
Wants=network-online.target
After=network-online.target

[Service]
Type=simple
User=$OPENCODE_USER
Group=$OPENCODE_GROUP
WorkingDirectory=$OPENCODE_WORK_DIR
Environment=HOME=$OPENCODE_HOME
EnvironmentFile=$ENV_FILE
ExecStart=/bin/bash -c 'export OPENCODE_SERVER_USERNAME="\$\$(printf "%%s" "\$\$OPENCODE_SERVER_USERNAME_B64" | base64 -d)"; export OPENCODE_SERVER_PASSWORD="\$\$(printf "%%s" "\$\$OPENCODE_SERVER_PASSWORD_B64" | base64 -d)"; unset OPENCODE_SERVER_USERNAME_B64 OPENCODE_SERVER_PASSWORD_B64; exec $OPENCODE_BIN serve --hostname 127.0.0.1 --port $OPENCODE_PORT --cors $PUBLIC_URL'
Restart=on-failure
RestartSec=5s
TimeoutStopSec=30s

[Install]
WantedBy=multi-user.target
UNIT
}

if ((dry_run)); then
  render_service
  exit 0
fi

if [[ ! -t 0 ]]; then
  printf 'Run this installer from an interactive terminal.\n' >&2
  exit 1
fi

if [[ ! -x "$OPENCODE_BIN" ]]; then
  printf 'OpenCode was not found at %s.\n' "$OPENCODE_BIN" >&2
  exit 1
fi

[[ -d "$OPENCODE_HOME" && -d "$OPENCODE_WORK_DIR" ]] || fail 'Home and working directory must exist.'
if systemctl list-unit-files cloudflared.service --no-legend 2>/dev/null | grep -q '^cloudflared.service'; then
  fail 'A cloudflared service already exists; refusing to overwrite it.'
fi
printf 'This installer requires sudo to install and enable boot services.\n'
sudo -v
version="$(sudo -u "$OPENCODE_USER" -g "$OPENCODE_GROUP" -H "$OPENCODE_BIN" --version)"
[[ "$version" == 1.* ]] || fail 'This installer requires OpenCode v1 server authentication.'

while true; do
  read -r -p 'Choose the OpenCode web username: ' opencode_username

  if [[ -z "$opencode_username" ]]; then
    printf 'The username cannot be empty.\n' >&2
  else
    break
  fi
done

while true; do
  read -r -s -p 'Choose the OpenCode web password: ' opencode_password
  printf '\n'
  read -r -s -p 'Confirm the OpenCode web password: ' opencode_password_confirm
  printf '\n'

  if [[ -z "$opencode_password" ]]; then
    printf 'The password cannot be empty.\n' >&2
  elif [[ "$opencode_password" != "$opencode_password_confirm" ]]; then
    printf 'The passwords did not match. Try again.\n' >&2
  else
    break
  fi
done
unset opencode_password_confirm

read -r -s -p 'Paste the Cloudflare Tunnel token: ' tunnel_token
printf '\n'
if [[ -z "$tunnel_token" ]]; then
  printf 'The tunnel token cannot be empty.\n' >&2
  exit 1
fi

tmp_dir="$(mktemp -d)"
trap 'rm -rf "$tmp_dir"; unset opencode_username opencode_password tunnel_token' EXIT

username_b64="$(printf '%s' "$opencode_username" | base64 -w 0)"
password_b64="$(printf '%s' "$opencode_password" | base64 -w 0)"
printf 'OPENCODE_SERVER_USERNAME_B64=%s\nOPENCODE_SERVER_PASSWORD_B64=%s\n' \
  "$username_b64" "$password_b64" >"$tmp_dir/opencode-web.env"
chmod 0600 "$tmp_dir/opencode-web.env"
unset username_b64 password_b64

render_service >"$tmp_dir/opencode-web.service"

printf 'Installing cloudflared from Cloudflare\047s official repository...\n'
sudo install -d -m 0755 /usr/share/keyrings
curl -fsSL https://pkg.cloudflare.com/cloudflare-main.gpg -o "$tmp_dir/cloudflare-main.gpg"
sudo install -m 0644 "$tmp_dir/cloudflare-main.gpg" /usr/share/keyrings/cloudflare-main.gpg
printf '%s\n' 'deb [signed-by=/usr/share/keyrings/cloudflare-main.gpg] https://pkg.cloudflare.com/cloudflared any main' >"$tmp_dir/cloudflared.list"
sudo install -m 0644 "$tmp_dir/cloudflared.list" /etc/apt/sources.list.d/cloudflared.list
sudo apt-get update
sudo apt-get install -y cloudflared

printf 'Installing the OpenCode boot service...\n'
sudo install -o root -g root -m 0600 "$tmp_dir/opencode-web.env" "$ENV_FILE"
sudo install -o root -g root -m 0644 "$tmp_dir/opencode-web.service" "$SERVICE_FILE"
sudo systemctl daemon-reload
sudo systemctl enable opencode-web.service
sudo systemctl restart opencode-web.service

printf 'Verifying OpenCode authentication before installing the tunnel...\n'
sudo systemctl is-enabled --quiet opencode-web.service
sudo systemctl is-active --quiet opencode-web.service

http_status="$(curl --silent --show-error --retry 8 --retry-connrefused --retry-delay 1 \
  --max-time 5 --output /dev/null --write-out '%{http_code}' "http://127.0.0.1:${OPENCODE_PORT}/api/info")"
if [[ "$http_status" != "401" ]]; then
  printf 'Expected an authenticated response (401) from OpenCode, received HTTP %s.\n' "$http_status" >&2
  exit 1
fi

printf 'Installing the Cloudflare Tunnel boot service...\n'
sudo cloudflared service install "$tunnel_token"
unset tunnel_token
sudo systemctl is-enabled --quiet cloudflared.service
sudo systemctl is-active --quiet cloudflared.service

printf '\nOpenCode is running at %s\n' "$PUBLIC_URL"
printf 'Username: %s\n' "$opencode_username"
printf 'Use the password you entered above.\n'
