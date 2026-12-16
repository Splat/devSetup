#!/usr/bin/env bash
# =============================================================================
# dev-session-gh-token.sh — print the GitHub token for the repo in <dir>
#
# Usage: dev-session-gh-token [dir]      (default: current directory)
#
# `gh` has one active account, but repos here use different identities through
# SSH host aliases (git@github.com-personal:..., git@github.com-work:...). This
# maps the origin remote's host alias to a gh account and prints that account's
# token, so callers can `export GH_TOKEN=...` for gh and the GitHub MCP server.
#
# Mapping file (~/.config/dev-session/accounts, or $DEV_SESSION_ACCOUNTS):
#   # ssh-host-alias = gh account
#   github.com-personal = Splat
#   github.com-work     = rdonah204_comcast
#   github.com          = rdonah204_comcast     # plain remotes (https, no alias)
#
# Prints nothing (exit 0) when there is no match, so gh keeps its active account.
# =============================================================================

set -u

dir="${1:-$PWD}"
file="${DEV_SESSION_ACCOUNTS:-$HOME/.config/dev-session/accounts}"
[ -r "$file" ] || exit 0
command -v gh >/dev/null 2>&1 || exit 0

url="$(git -C "$dir" remote get-url origin 2>/dev/null)" || exit 0

# git@host:owner/repo, ssh://git@host/owner/repo, https://host/owner/repo
host="${url#*://}"
host="${host#*@}"
host="${host%%[:/]*}"
[ -n "$host" ] || exit 0

account="$(awk -F= -v h="$host" '
  /^[[:space:]]*(#|$)/ { next }
  { k = $1; v = $2; sub(/#.*/, "", v)
    gsub(/^[[:space:]]+|[[:space:]]+$/, "", k); gsub(/^[[:space:]]+|[[:space:]]+$/, "", v)
    if (k == h) { print v; exit } }' "$file")"
[ -n "$account" ] || exit 0

gh auth token --hostname github.com --user "$account" 2>/dev/null || true
