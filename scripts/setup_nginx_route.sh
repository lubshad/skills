#!/usr/bin/env bash
set -euo pipefail

SERVER_HOST="${SERVER_HOST:-}"
SERVER_USER=""
SERVER_PORT="${SERVER_PORT:-22}"
SSH_KEY="${SSH_KEY:-personal}"

APP_NAME="${APP_NAME:-}"
SERVER_NAME="${SERVER_NAME:-}"
APP_PORT="${APP_PORT:-}"
DOCUMENT_ROOT="${DOCUMENT_ROOT:-}"
SSL_EMAIL="${SSL_EMAIL:-}"

SCRIPT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
BENCH_ROOT="$(cd "$SCRIPT_DIR/../.." && pwd)"

RED='\033[0;31m'
GREEN='\033[0;32m'
BLUE='\033[0;34m'
YELLOW='\033[1;33m'
NC='\033[0m'

print_status() { echo -e "${BLUE}[INFO]${NC} $1"; }
print_success() { echo -e "${GREEN}[SUCCESS]${NC} $1"; }
print_error() { echo -e "${RED}[ERROR]${NC} $1" >&2; }
print_warning() { echo -e "${YELLOW}[WARNING]${NC} $1"; }

usage() {
  cat <<EOF
Usage: $0 --host HOST --ssh-user USER --app-name NAME --server-name NAME (--app-port PORT | --document-root PATH) --ssl-email EMAIL [OPTIONS]
       $0 --host HOST --ssh-user USER --app-name NAME (--check | --test | --reload | --remove) [OPTIONS]

Set up nginx routing for an application service or a static site.
Setup installs Certbot and configures Let's Encrypt SSL for every domain in --server-name.

Required:
  --host HOST             Remote server host/IP
  --ssh-user USER         Remote SSH login user
  --app-name NAME         Nginx site name, e.g. coreaxis
Required for route setup:
  --server-name NAME      Nginx server_name value, e.g. "example.com www.example.com"
  --ssl-email EMAIL       Let's Encrypt registration email (or set SSL_EMAIL)
  Choose exactly one:
  --app-port PORT         Local service port nginx proxies to, e.g. 3100
  --document-root PATH    Static site directory nginx serves directly, e.g. /var/www/zeronic

Options:
  --ssh-key PATH          SSH private key path (default: $SSH_KEY)
  --ssh-port PORT         SSH port (default: $SERVER_PORT)
  --check                 Check remote nginx status and site config
  --test                  Test remote nginx config
  --reload                Reload remote nginx
  --remove                Remove this nginx site config and reload nginx
  -h, --help              Show this help

Examples:
  $0 --host coreaxissolutions.in --ssh-user root --app-name coreaxis --server-name "coreaxissolutions.in www.coreaxissolutions.in" --app-port 3100 --ssl-email admin@coreaxissolutions.in --ssh-key personal
  $0 --host coreaxissolutions.in --ssh-user dockeruser --app-name masarnext --server-name masar.example.com --app-port 3200 --ssl-email admin@example.com
  $0 --host 203.0.113.10 --app-name zeronic --server-name "zeronic.app www.zeronic.app" --document-root /var/www/zeronic --ssl-email admin@zeronic.app --ssh-user dockeruser --ssh-key personal
EOF
}

fail() {
  print_error "$1"
  exit 1
}

require_command() {
  command -v "$1" >/dev/null 2>&1 || fail "Required command not found: $1"
}

resolve_path() {
  local path_value="$1"

  path_value="${path_value/#\~/$HOME}"

  if [[ "$path_value" = /* ]]; then
    echo "$path_value"
    return
  fi

  if [ -e "$PWD/$path_value" ]; then
    printf '%s/%s\n' "$(cd "$(dirname "$PWD/$path_value")" && pwd)" "$(basename "$path_value")"
    return
  fi

  if [ -e "$BENCH_ROOT/$path_value" ]; then
    printf '%s/%s\n' "$(cd "$(dirname "$BENCH_ROOT/$path_value")" && pwd)" "$(basename "$path_value")"
    return
  fi

  if [ -e "$SCRIPT_DIR/$path_value" ]; then
    printf '%s/%s\n' "$(cd "$(dirname "$SCRIPT_DIR/$path_value")" && pwd)" "$(basename "$path_value")"
    return
  fi

  echo "$path_value"
}

ssh_target() {
  printf '%s@%s' "$SERVER_USER" "$SERVER_HOST"
}

remote_privileged() {
  local command="$1"
  ssh -i "$SSH_KEY" -p "$SERVER_PORT" "$(ssh_target)" \
    "if [ \"\$(id -u)\" -eq 0 ]; then bash -lc $(printf '%q' "$command"); elif sudo -n true >/dev/null 2>&1; then sudo -n bash -lc $(printf '%q' "$command"); else echo 'Passwordless sudo is required for nginx setup. Connect as root or grant this user NOPASSWD sudo access.' >&2; exit 1; fi"
}

nginx_config() {
  if [[ -n "$DOCUMENT_ROOT" ]]; then
    cat <<EOF
server {
    listen 80;
    listen [::]:80;
    server_name $SERVER_NAME;

    root $DOCUMENT_ROOT;
    index index.html;
    client_max_body_size 25m;

    location / {
        try_files \$uri \$uri/ /index.html;
    }

    access_log /var/log/nginx/${APP_NAME}.access.log;
    error_log /var/log/nginx/${APP_NAME}.error.log;
}
EOF
    return
  fi

  cat <<EOF
server {
    listen 80;
    listen [::]:80;
    server_name $SERVER_NAME;

    client_max_body_size 25m;

    location / {
        proxy_pass http://127.0.0.1:$APP_PORT;
        proxy_http_version 1.1;
        proxy_set_header Host \$host;
        proxy_set_header X-Real-IP \$remote_addr;
        proxy_set_header X-Forwarded-For \$proxy_add_x_forwarded_for;
        proxy_set_header X-Forwarded-Proto \$scheme;
        proxy_set_header Upgrade \$http_upgrade;
        proxy_set_header Connection "upgrade";
        proxy_read_timeout 60s;
        proxy_connect_timeout 60s;
    }

    access_log /var/log/nginx/${APP_NAME}.access.log;
    error_log /var/log/nginx/${APP_NAME}.error.log;
}
EOF
}

certbot_command() {
  local command email domain
  email="$(printf '%q' "$SSL_EMAIL")"
  command="certbot --nginx --non-interactive --agree-tos --redirect --email $email"

  for domain in $SERVER_NAME; do
    command="$command -d $(printf '%q' "$domain")"
  done

  printf '%s' "$command"
}

CHECK_ONLY=0
RELOAD_ONLY=0
TEST_ONLY=0
REMOVE_CONFIG=0

while [[ $# -gt 0 ]]; do
  case "$1" in
    --host)
      SERVER_HOST="${2:-}"
      shift 2
      ;;
    --app-name)
      APP_NAME="${2:-}"
      shift 2
      ;;
    --server-name)
      SERVER_NAME="${2:-}"
      shift 2
      ;;
    --app-port)
      APP_PORT="${2:-}"
      shift 2
      ;;
    --document-root)
      DOCUMENT_ROOT="${2:-}"
      shift 2
      ;;
    --ssh-user)
      SERVER_USER="${2:-}"
      shift 2
      ;;
    --ssh-key)
      SSH_KEY="${2:-}"
      shift 2
      ;;
    --ssh-port)
      SERVER_PORT="${2:-}"
      shift 2
      ;;
    --ssl-email)
      [[ -n "${2:-}" && "$2" != -* ]] || fail "--ssl-email requires an email address"
      SSL_EMAIL="$2"
      shift 2
      ;;
    --check)
      CHECK_ONLY=1
      shift
      ;;
    --test)
      TEST_ONLY=1
      shift
      ;;
    --reload)
      RELOAD_ONLY=1
      shift
      ;;
    --remove)
      REMOVE_CONFIG=1
      shift
      ;;
    -h|--help)
      usage
      exit 0
      ;;
    *)
      fail "Unknown option: $1"
      ;;
  esac
done

argument_errors=()
[[ -n "$SERVER_HOST" ]] || argument_errors+=("--host is required")
[[ -n "$SERVER_USER" ]] || argument_errors+=("--ssh-user is required")
[[ -n "$APP_NAME" ]] || argument_errors+=("--app-name is required")

if [[ "$CHECK_ONLY" -eq 0 && "$RELOAD_ONLY" -eq 0 && "$TEST_ONLY" -eq 0 && "$REMOVE_CONFIG" -eq 0 ]]; then
  [[ -n "$SERVER_NAME" ]] || argument_errors+=("--server-name is required")
  [[ -n "$SSL_EMAIL" ]] || argument_errors+=("--ssl-email is required (or set SSL_EMAIL)")
  if [[ -n "$APP_PORT" && -n "$DOCUMENT_ROOT" ]]; then
    argument_errors+=("Use either --app-port or --document-root, not both")
  elif [[ -z "$APP_PORT" && -z "$DOCUMENT_ROOT" ]]; then
    argument_errors+=("Either --app-port or --document-root is required")
  fi
fi

if ((${#argument_errors[@]})); then
  printf 'Error: %s\n' "${argument_errors[@]}" >&2
  usage >&2
  exit 1
fi

SSH_KEY="$(resolve_path "$SSH_KEY")"
NGINX_CONFIG_FILE="/etc/nginx/sites-available/$APP_NAME"
NGINX_CONFIG_ENABLED="/etc/nginx/sites-enabled/$APP_NAME"

require_command ssh
[[ -f "$SSH_KEY" ]] || fail "SSH key not found: $SSH_KEY"

if [[ "$CHECK_ONLY" -eq 1 ]]; then
  print_status "Checking nginx status for $APP_NAME on $SERVER_HOST..."
  remote_privileged "if command -v nginx >/dev/null 2>&1; then echo 'Nginx is installed'; else echo 'Nginx is not installed'; exit 1; fi; if systemctl is-active --quiet nginx; then echo 'Nginx is running'; else echo 'Nginx is not running'; fi; if [ -f '$NGINX_CONFIG_FILE' ]; then echo 'Config exists: $NGINX_CONFIG_FILE'; else echo 'Config missing'; fi; if [ -L '$NGINX_CONFIG_ENABLED' ]; then echo 'Config enabled: $NGINX_CONFIG_ENABLED'; else echo 'Config not enabled'; fi"
  exit 0
fi

if [[ "$TEST_ONLY" -eq 1 ]]; then
  print_status "Testing nginx configuration on $SERVER_HOST..."
  remote_privileged "nginx -t"
  print_success "Nginx configuration test passed"
  exit 0
fi

if [[ "$RELOAD_ONLY" -eq 1 ]]; then
  print_status "Reloading nginx on $SERVER_HOST..."
  remote_privileged "systemctl reload nginx"
  print_success "Nginx reloaded"
  exit 0
fi

if [[ "$REMOVE_CONFIG" -eq 1 ]]; then
  print_status "Removing nginx config for $APP_NAME on $SERVER_HOST..."
  remote_privileged "rm -f '$NGINX_CONFIG_ENABLED' '$NGINX_CONFIG_FILE' && nginx -t && systemctl reload nginx"
  print_success "Nginx config removed for $APP_NAME"
  exit 0
fi

if [[ -n "$DOCUMENT_ROOT" ]]; then
  print_status "Setting up nginx to serve $DOCUMENT_ROOT for $SERVER_NAME on $SERVER_HOST..."
else
  print_status "Setting up nginx for $SERVER_NAME -> 127.0.0.1:$APP_PORT on $SERVER_HOST..."
fi

tmp_dir="$(mktemp -d)"
trap 'rm -rf "$tmp_dir"' EXIT
nginx_config > "$tmp_dir/$APP_NAME.nginx.conf"

remote_privileged "if ! command -v nginx >/dev/null 2>&1; then apt-get update && DEBIAN_FRONTEND=noninteractive apt-get install -y nginx; fi; systemctl enable nginx; systemctl start nginx; install -d /etc/nginx/sites-available /etc/nginx/sites-enabled"

if [[ -n "$DOCUMENT_ROOT" ]]; then
  remote_privileged "install -d -o '$SERVER_USER' -g '$SERVER_USER' '$DOCUMENT_ROOT'"
fi

print_status "Uploading nginx config..."
scp -i "$SSH_KEY" -P "$SERVER_PORT" "$tmp_dir/$APP_NAME.nginx.conf" "$(ssh_target):/tmp/$APP_NAME.nginx.conf"

remote_privileged "mv '/tmp/$APP_NAME.nginx.conf' '$NGINX_CONFIG_FILE' && chown root:root '$NGINX_CONFIG_FILE' && chmod 644 '$NGINX_CONFIG_FILE' && ln -sfn '$NGINX_CONFIG_FILE' '$NGINX_CONFIG_ENABLED' && nginx -t && systemctl reload nginx"

if [[ -n "$DOCUMENT_ROOT" ]] && ! remote_privileged "test -f '$DOCUMENT_ROOT/index.html'"; then
  print_warning "Static document root has no index.html yet: $DOCUMENT_ROOT. Deploy the built site before serving this domain."
fi

print_status "Installing Certbot and configuring SSL..."
remote_privileged "apt-get update && DEBIAN_FRONTEND=noninteractive apt-get install -y certbot python3-certbot-nginx"
remote_privileged "$(certbot_command) && nginx -t && systemctl reload nginx"
print_success "SSL configured for: $SERVER_NAME"

print_success "Nginx setup completed for $APP_NAME on $SERVER_HOST"
