#!/usr/bin/env bash
# Run from a workstation; the helper connects to the frontend host by default.
set -euo pipefail
exec python3 "$(dirname "${BASH_SOURCE[0]}")/mcp_proxy_config.py" "$@"
